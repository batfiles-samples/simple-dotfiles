# simple-dotfiles

A small, working [batfiles](https://github.com/abatkin/batfiles) repository for
zsh, git, neovim, tmux, and a couple of scripts. Try it in a temporary
directory, then use it as a starting point for your own.

Your dotfiles are ordinary files in a Git repository.
[`batfiles.toml`](batfiles.toml) says where each one belongs, and
`batfiles sync` puts it there:

```text
files/                 ->  ~/.<name>                  each file, with a dot added
  ackrc gitconfig zshenv zshrc
bin/                   ->  ~/.local/bin/<name>        each script
  proj scratch
git/gitignore          ->  ~/.config/git/ignore       under another name
shell/aliases.zsh      ->  ~/.config/zsh/aliases.zsh
editor/nvim/           ->  ~/.config/nvim             the whole directory
tmux/tmux.conf         ->  ~/.config/tmux/tmux.conf
git/gitconfig.local    ->  ~/.gitconfig.local         a copy, for you to edit
```

Anything the manifest does not mention, such as this file and `notes/`, is not
installed.

## Choose an action

The manifest uses three kinds of action:

| Action | Use it for | If you edit the installed file |
| --- | --- | --- |
| `symlink-dir` | A directory of files that keep their names. New files need no new entry. | You are editing the file in this repository |
| `symlink` | One file or directory that needs a name or place of its own | You are editing the file in this repository |
| `copy` | A starting file that will differ on each machine | Your edit stays on this machine, and later syncs keep it |

Both symlink actions can deal with a directory. `symlink-dir` on `bin/` links
each script into `~/.local/bin`, which other programs can install into as well.
`symlink` on `editor/nvim` makes `~/.config/nvim` itself a link, so everything
in it lives here.

## Before you start

- [batfiles](https://github.com/abatkin/batfiles/blob/main/docs/guides/install.md)
  on your `PATH`, and Git.
- Linux or macOS. Symlink actions fail on Windows.
- zsh, neovim, tmux, and ack are needed only to use the installed files.

## Try it in a temporary directory

`BATFILES_HOME` moves only the destinations. Set the other three as well, so the
trial does not use your real configuration, cache, or action history:

```sh
git clone https://github.com/batfiles-samples/simple-dotfiles.git
cd simple-dotfiles
demo="$(mktemp -d)"
export BATFILES_DIR="$PWD" BATFILES_HOME="$demo/home"
export BATFILES_CONFIG_DIR="$demo/config" BATFILES_CACHE_DIR="$demo/cache"
export BATFILES_STATE_DIR="$demo/state"
```

Add a `.gitconfig`, to see what happens to a file you already have, and preview:

```sh
mkdir -p "$BATFILES_HOME"
echo "# my old settings" > "$BATFILES_HOME/.gitconfig"
batfiles sync --dry-run
```

The preview lists every change and makes none of them. Paths are shortened here:

```text
would link ~/.ackrc -> files/ackrc
would back up ~/.gitconfig to ~/.gitconfig.batfiles-backup-20261227T064706Z
would link ~/.gitconfig -> files/gitconfig
would link ~/.zshenv -> files/zshenv
would link ~/.zshrc -> files/zshrc
would create ~/.local/bin
would link ~/.local/bin/proj -> bin/proj
would link ~/.local/bin/scratch -> bin/scratch
would link ~/.config/git/ignore -> git/gitignore
would link ~/.config/zsh/aliases.zsh -> shell/aliases.zsh
would link ~/.config/nvim -> editor/nvim
would link ~/.config/tmux/tmux.conf -> tmux/tmux.conf
would copy ~/.gitconfig.local from git/gitconfig.local
```

**A file in the way is backed up beside itself, then replaced.** To leave such
files alone instead, add `--no-overwrite`; to be asked about each one, add
`--interactive`.

Apply it, then sync again:

```sh
batfiles sync
batfiles sync
```

The first reports the same changes as done: `backed up`, `linked`, `created`,
`copied`. The second prints nothing, because everything is already right.
`batfiles sync -v` lists what it checked.

### Edit the copy

`~/.gitconfig` is a link to this repository, so your name and email do not
belong in it. It includes `~/.gitconfig.local`, which is a copy. Edit that, and
sync again:

```sh
cat > "$BATFILES_HOME/.gitconfig.local" <<'EOF'
[user]
	name = Your Name
	email = you@example.com
EOF
batfiles sync -v
```

The last line says `kept`, and your edit is still there. A later change to
`git/gitconfig.local` in the repository does not reach this machine either. To
start again from the repository's version, ask for it. Your edited file is
backed up first:

```sh
batfiles apply-action --id gitconfig-local --refresh-content
```

### Add a dotfile

Put a file in `files/` and sync. The manifest does not change:

```sh
echo "set completion-ignore-case on" > files/inputrc
batfiles sync
```

```text
linked ~/.inputrc -> files/inputrc
```

Batfiles does not uninstall. If you delete `files/inputrc`, delete the link too:

```sh
rm files/inputrc "$BATFILES_HOME/.inputrc"
```

### Run part of it

Each action has an `id` and a `group`:

```sh
batfiles apply-action --id tmux      # one action
batfiles apply-group --group shell   # every action in a group
batfiles sync --skip-group editor    # everything else, this time
batfiles disable-group editor        # skip it on this machine from now on
batfiles enable-group editor
```

Everything is installed already, so only the last two print anything. Disabling
a group does not remove what it installed.

### Clean up

```sh
rm -rf "$demo"
unset demo BATFILES_DIR BATFILES_HOME BATFILES_CONFIG_DIR BATFILES_CACHE_DIR BATFILES_STATE_DIR
```

## Use it for real

1. Copy this repository to `~/dotfiles`, where batfiles looks by default, and
   replace the files with your own.
2. Run `batfiles sync --dry-run` and look for `would back up`. Those are files
   you already have. Move anything you want to keep from them into the
   repository.
3. Run `batfiles sync`.
4. Put your name and email in `~/.gitconfig.local`. Git refuses to commit
   without them. If you had a `~/.gitconfig`, they are in its backup.

Two things to know afterwards:

- `git config --global` writes to `~/.gitconfig`, and so to this repository. Use
  `git config --file ~/.gitconfig.local` for settings that belong to one machine.
- Batfiles never deletes a backup. Remove them when you no longer need them.

## Include it from another repository

Another batfiles repository can run these actions as part of its own. This one
takes only the `editor` and `tmux` groups:

```toml
[remotes.simple]
type = "git"
url = "https://github.com/batfiles-samples/simple-dotfiles.git"

[[actions]]
type = "include-remote"
id = "simple"
remote = "simple"
install-groups = ["editor", "tmux"]
```

See [share configuration between repositories](https://github.com/abatkin/batfiles/blob/main/docs/guides/composition.md).

## Next

- [coding-agents](https://github.com/batfiles-samples/coding-agents) generates a
  file from a template and manages one setting in another.
- [Everyday use](https://github.com/abatkin/batfiles/blob/main/docs/guides/everyday.md)
  covers previews, conflicts, and selecting actions.
- [Configure a machine](https://github.com/abatkin/batfiles/blob/main/docs/guides/machines.md)
  covers differences between machines.
- Reference: [`symlink`](https://github.com/abatkin/batfiles/blob/main/docs/actions/symlink.md) ·
  [`symlink-dir`](https://github.com/abatkin/batfiles/blob/main/docs/actions/symlink-dir.md) ·
  [`copy`](https://github.com/abatkin/batfiles/blob/main/docs/actions/copy.md) ·
  [safety](https://github.com/abatkin/batfiles/blob/main/docs/safety.md)
