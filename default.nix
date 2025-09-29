{
  clientPkgs ? import <nixpkgs> { },
  crossDeviceNativePkgs ? clientPkgs.pkgsCross.aarch64-multiplatform.pkgsStatic,
  dataDir ? "/data/local/tmp/best-adb-shell",
}:
let
  prefix = "${dataDir}/usr";
in
rec {
  tools = clientPkgs.symlinkJoin {
    name = "best-adb-shell-tools";
    paths = [
      (clientPkgs.writeTextDir "etc/sys.inputrc" (builtins.readFile ./inputrc))
      (clientPkgs.writeTextDir "etc/sys.bashrc" ''
        export PATH="${prefix}/bin:$PATH"
        export HOME=${dataDir}

        HISTFILE=~/.bash_history

        # Borrowed from NixOS :)
        PROMPT_COLOR="1;31m"
        ((UID)) && PROMPT_COLOR="1;32m"
        PS1="\n\[\033[$PROMPT_COLOR\][\[\e]0;shell@Android: \w\a\]shell@Android:\w]\\$\[\033[0m\] "

        # from my personal Nix config
        # https://askubuntu.com/questions/67283/is-it-possible-to-make-writing-to-bash-history-immediate/1540574#1540574
        PS0="$PS0"'$(history -a)'
        PROMPT_COMMAND+=( 'history -n' )

        # from my personal Nix config
        alias eza='eza --classify --group-directories-first --color=auto --group --time-style=long-iso --git --icons'
        alias ls='eza'

        alias ip='ip -c' # add color

        . ${prefix}/share/bash-completion/bash_completion
      '')
      ((crossDeviceNativePkgs.bashFHS.override (prev: {
        readline = prev.readline.overrideAttrs (previousAttrs: {
          postPatch = (previousAttrs.postPatch or "") + ''
            substituteInPlace rlconf.h \
              --replace-fail '/etc/inputrc' '${prefix}/etc/sys.inputrc'
          '';
        });
      })).overrideAttrs (
        finalAttrs: previousAttrs: {
          env.NIX_CFLAGS_COMPILE = builtins.replaceStrings ["/etc/bashrc"] ["${prefix}/etc/sys.bashrc"] previousAttrs.env.NIX_CFLAGS_COMPILE;
        }
      ))
      crossDeviceNativePkgs.bash-completion
      # e.g. lsns
      # TODO: https://github.com/uutils/util-linux
      (crossDeviceNativePkgs.util-linux.override {
        # minimal
        shadowSupport = false;
        pamSupport = false;
        systemdSupport = false;
        cryptsetupSupport = false;
        nlsSupport = false;
        ncursesSupport = false;
        translateManpages = false;
      })
      crossDeviceNativePkgs.rsync
      # TODO: uutils coreutils
      (crossDeviceNativePkgs.busybox.override {
        enableAppletSymlinks = false;
      })
      crossDeviceNativePkgs.eza
    ];
  };
  tools-collection = clientPkgs.runCommand "best-adb-shell-tools-collection" { } ''
    mkdir $out
    cd ${tools}

    # Don't let `cp` create the directories with no write permission.
    mkdir $out/{bin,etc}

    cp --parents --dereference --recursive bin/{bash,lsns,lsblk,rsync,busybox,eza} share/bash-completion etc/sys.{bashrc,inputrc} $out
  '';
  uploader = clientPkgs.writeShellApplication {
    name = "best-adb-shell-uploader";
    runtimeInputs = [ clientPkgs.android-tools ];
    text = ''
      # shellcheck disable=SC2086
      adb ''${ADB_OPTS:-} shell '[ -d ${prefix} ] && rm -r ${prefix} || true'
      # shellcheck disable=SC2086
      adb ''${ADB_OPTS:-} push ${tools-collection} ${prefix}
    '';
  };
  runner = clientPkgs.writeShellApplication {
    name = "best-adb-shell-runner";
    runtimeInputs = [ clientPkgs.android-tools ];
    text = ''
      # shellcheck disable=SC2086
      adb ''${ADB_OPTS:-} shell -t ${prefix}/bin/bash
    '';
  };
}
