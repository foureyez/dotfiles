# dotfiles

Custom dotfiles configurations managed with [chezmoi](https://github.com/twpayne/chezmoi)

## Setup

```sh
chezmoi init https://github.com/foureyez/dotfiles.git
chezmoi apply -v
```

## Zsh

- [OhMyZsh](https://github.com/ohmyzsh/ohmyzsh)
- [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- [fzf](https://github.com/junegunn/fzf) and [zoxide](https://github.com/ajeetdsouza/zoxide)

## Neovim

Config lives in `dot_config/nvim`, plugins managed by [lazy.nvim](https://github.com/folke/lazy.nvim).
