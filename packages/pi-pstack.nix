{ pkgs }:

let
  # pstack 0.15.51. Fetch only the audited standalone skills, not the plugin.
  rev = "aa9d1dfec8a1e0a24e6cd71fb4f85d8ce66e75cb";
  upstream = "https://raw.githubusercontent.com/cursor/plugins/${rev}/pstack";
  skills = {
    in-your-own-words = "sha256-+ounTifXvjcdwnDseLv4FkEUd9DfqxhTVshhrI3UE60=";
    sharpen = "sha256-qsT45qH/1w43YzFNs308LrDP6gi8Y+mJB6ym2uA0MDE=";
    unslop = "sha256-K4I/0GngMcFCAYC+jg1PXi/SW/LEKASeXINcWaSJteA=";
    why = "sha256-a2WzGA8fG9O2lteTPa+QB0dBDIKTHSIKP1epit2xwP0=";
  };
  license = pkgs.fetchurl {
    url = "${upstream}/LICENSE";
    hash = "sha256-vJV8pr7gJ5JWahoCjRBeAuJHxud88FcGFnQnPad7IA4=";
  };
  installSkill = name: hash:
    let
      src = pkgs.fetchurl {
        name = "pstack-${name}-SKILL.md";
        url = "${upstream}/skills/${name}/SKILL.md";
        inherit hash;
      };
    in ''
      mkdir -p "$out/pstack-${name}"
      # Pi registers commands by frontmatter name, not directory name.
      substitute ${src} "$out/pstack-${name}/SKILL.md" \
        --replace-fail $'---\nname: ${name}\n' $'---\nname: pstack-${name}\n'
    '';
in
pkgs.runCommand "pi-pstack-skills" { } ''
  ${pkgs.lib.concatStringsSep "\n" (pkgs.lib.mapAttrsToList installSkill skills)}
  cp ${license} "$out/LICENSE"
''
