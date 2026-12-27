#!/bin/sh
# Run the README's walkthrough with the batfiles on PATH, or the one named by
# $BATFILES, and check the results. Everything happens in a temporary
# directory, on a copy of this repository.

set -eu

bat="${BATFILES:-batfiles}"
source="$(cd "$(dirname "$0")/.." && pwd)"
demo="$(mktemp -d)"
trap 'rm -rf "$demo"' EXIT

mkdir "$demo/repo" "$demo/home"
(cd "$source" && tar -cf - --exclude=.git .) | (cd "$demo/repo" && tar -xf -)

# HOME as well, so that Git reads the installed configuration.
export HOME="$demo/home" XDG_CONFIG_HOME="$demo/home/.config"
export GIT_CONFIG_NOSYSTEM=1
export BATFILES_DIR="$demo/repo" BATFILES_HOME="$demo/home"
export BATFILES_CONFIG_DIR="$demo/config" BATFILES_CACHE_DIR="$demo/cache"
export BATFILES_STATE_DIR="$demo/state"

fail() {
	printf 'FAILED: %s\n' "$1" >&2
	printf 'last output:\n%s\n' "$out" >&2
	exit 1
}

# Run batfiles, keeping what it printed in $out.
run() {
	printf '+ batfiles %s\n' "$*"
	out="$("$bat" "$@" 2>&1)" || fail "batfiles $* exited with an error"
}

says() {
	case "$out" in
	*"$1"*) ;;
	*) fail "expected the output to contain: $1" ;;
	esac
}

silent() {
	[ -z "$out" ] || fail "expected no output"
}

# linked <installed path> <repository path>
linked() {
	[ "$(readlink "$HOME/$1")" = "$BATFILES_DIR/$2" ] || fail "$HOME/$1 is not a link to $2"
}

backups() {
	find "$HOME" -name "$1.batfiles-backup-*" | wc -l | tr -d ' '
}

run --version
printf '%s\n' "$out"

# Preview: names the conflict, changes nothing.
echo "# my old settings" >"$HOME/.gitconfig"
run sync --dry-run
says "would back up $HOME/.gitconfig to "
says "would copy $HOME/.gitconfig.local from "
[ "$(ls -A "$HOME")" = .gitconfig ] || fail "the preview changed the home directory"
run sync --dry-run --no-overwrite
says "would skip $HOME/.gitconfig: "

# First sync.
run sync
linked .ackrc files/ackrc
linked .gitconfig files/gitconfig
linked .zshenv files/zshenv
linked .zshrc files/zshrc
linked .local/bin/proj bin/proj
linked .local/bin/scratch bin/scratch
linked .config/git/ignore git/gitignore
linked .config/zsh/aliases.zsh shell/aliases.zsh
linked .config/nvim editor/nvim
linked .config/tmux/tmux.conf tmux/tmux.conf
cmp "$HOME/.gitconfig.local" "$BATFILES_DIR/git/gitconfig.local" || fail "the seed differs from its source"
[ ! -L "$HOME/.gitconfig.local" ] || fail "the seed is a link"
[ "$(cat "$HOME"/.gitconfig.batfiles-backup-*)" = "# my old settings" ] || fail "the old .gitconfig was not backed up"
if git config user.email; then fail "the seed sets an email"; fi

# Unchanged repeat.
run sync
silent

# An edited seed is kept, and Git reads it.
printf '[user]\n\tname = Your Name\n\temail = you@example.com\n' >"$HOME/.gitconfig.local"
run sync
silent
run sync -v
says "kept $HOME/.gitconfig.local"
[ "$(git config user.email)" = you@example.com ] || fail "Git does not read ~/.gitconfig.local"

# Until asked for the repository's version, after a backup.
run apply-action --id gitconfig-local --refresh-content
says "refreshed $HOME/.gitconfig.local"
[ "$(backups .gitconfig.local)" = 1 ] || fail "the edited seed was not backed up"

# A new file needs no manifest change, and is not uninstalled.
echo "set completion-ignore-case on" >"$BATFILES_DIR/files/inputrc"
run sync
says "linked $HOME/.inputrc"
rm "$BATFILES_DIR/files/inputrc"
run sync
silent
[ -L "$HOME/.inputrc" ] || fail "the link was uninstalled"
rm "$HOME/.inputrc"

# Selection.
rm "$HOME/.config/tmux/tmux.conf" "$HOME/.config/nvim" "$HOME/.zshrc"
run apply-action --id tmux
linked .config/tmux/tmux.conf tmux/tmux.conf
run apply-group --group shell
linked .zshrc files/zshrc
run sync --skip-group editor
silent
run disable-group editor
run sync
silent
run enable-group editor
run sync
linked .config/nvim editor/nvim

# Included from another repository, without network access.
git -C "$BATFILES_DIR" init -q
git -C "$BATFILES_DIR" add -A
git -C "$BATFILES_DIR" -c user.name=Test -c user.email=test@example.com commit -qm "Sample"
mkdir "$demo/leaf"
cat >"$demo/leaf/batfiles.toml" <<EOF
[remotes.simple]
type = "git"
url = "$BATFILES_DIR"

[[actions]]
type = "include-remote"
id = "simple"
remote = "simple"
install-groups = ["editor", "tmux"]
EOF
export BATFILES_DIR="$demo/leaf" BATFILES_HOME="$demo/leaf-home"
run sync
[ -L "$BATFILES_HOME/.config/nvim" ] || fail "the inclusion did not install nvim"
[ -L "$BATFILES_HOME/.config/tmux/tmux.conf" ] || fail "the inclusion did not install tmux"
[ ! -e "$BATFILES_HOME/.zshrc" ] || fail "the inclusion installed a group it did not select"
run sync
silent

echo "All checks passed."
