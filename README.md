# best-adb-shell

Subjectively the best improvement to `adb shell`.

![screenshot](screenshot.png)

## Tools

- Bash with completions, colors and **shell history**
- `lsns` and `lsblk` from `util-linux`
- rsync
- busybox (multi-call binary only)
- [eza](https://github.com/eza-community/eza)

## Usage

1. Install [Nix](https://nixos.org/) with the new `nix` command enabled.
2. Run `nix run -f default.nix uploader` to upload the configuration to an Android device over ADB.
3. Run `nix run -f default.nix runner` to run the improved `adb shell`.

## TODO

- [ ] Build with bionic libc instead of musl libc to get e.g. username resolution.
