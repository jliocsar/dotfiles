# SF Pro, from the same community mirror system:fonts used.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation {
  pname = "sf-pro";
  version = "0-unstable";

  src = fetchurl {
    url = "https://github.com/sahibjotsaggu/San-Francisco-Pro-Fonts/raw/refs/heads/master/SF-Pro.ttf";
    hash = "sha256-IWyPcPw1+4Fh0Dp/jd9f/1dg4YeWiNcOsg7Zd5uP/uI=";
  };

  dontUnpack = true;
  installPhase = ''
    install -Dm644 $src $out/share/fonts/truetype/SF-Pro.ttf
  '';

  meta.license = lib.licenses.unfree;
}
