# Anomaly's apps (hex, hokum): native Rust .debs. Their download URLs are
# content-addressed (the sha256 is in the path), so a bump is: follow
# https://anoma.ly/<app>/download/linux-x64-deb, copy the new hash + version.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeBinaryWrapper,
  alsa-lib,
  openssl,
  curl,
  vulkan-loader,
  wayland,
  libxkbcommon,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  pname,
  version,
  sha256,
}:
stdenv.mkDerivation {
  inherit pname version;

  src = fetchurl {
    url = "https://anoma.ly/release/${pname}/files/${sha256}/${pname}.deb";
    inherit sha256;
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeBinaryWrapper
  ];
  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    openssl
    libxkbcommon
    vulkan-loader
    wayland
    libx11
    libxcb
    libxcursor
    libxi
  ];

  unpackPhase = "dpkg-deb -x $src .";

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out/
    # vulkan, wayland and X are dlopen()ed at runtime; autoPatchelf can't see them.
    wrapProgram $out/bin/${pname} \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          vulkan-loader
          wayland
          libxkbcommon
          libx11
          libxcb
          libxcursor
          libxi
        ]
      } \
      --prefix PATH : ${lib.makeBinPath [ curl ]}
    # The units and the D-Bus service name /usr/bin.
    for f in $(grep -rl /usr/bin $out/lib $out/share 2>/dev/null); do
      substituteInPlace $f --replace-quiet /usr/bin/${pname} $out/bin/${pname}
    done
    runHook postInstall
  '';

  meta = {
    homepage = "https://anoma.ly";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
