{ pkgs }:

let
  # Both projects ship a single executable in their Darwin release archives.
  releaseTool = { name, version, arm64, amd64 }:
    let
      inherit (pkgs.stdenv.hostPlatform) isAarch64;
      arch = if isAarch64 then "arm64" else "amd64";
      src = pkgs.fetchurl {
        url = "https://github.com/kunchenguid/${name}/releases/download/v${version}/${name}-v${version}-darwin-${arch}.tar.gz";
        sha256 = if isAarch64 then arm64 else amd64;
      };
    in
    pkgs.runCommand "${name}-${version}" { } ''
      tar -xzf ${src}
      install -Dm755 ${name} "$out/bin/${name}"
    '';
in
[
  (releaseTool {
    name = "treehouse";
    version = "3.1.8";
    arm64 = "007c55c26e0bd8b672b1a917465f06c3f89d93a66cd171364ffb65743d268601";
    amd64 = "6be7f71cc8c6a1fbf40311af8ee3c45459c72afbab2c93dc2f80a183427bcbeb";
  })
  (releaseTool {
    name = "no-mistakes";
    version = "1.106.1";
    arm64 = "3105ae3ffd9f5f6dc27674302dcd126a89ba9c23d43ecb8be5e266ac52f1472c";
    amd64 = "a1df9a1e456e265c989ddb17968317f3d21bf80b23b9828cbd426777f279bfb1";
  })
]
