# A CLI published to npm, installed the way `npm i -g` would, but pinned.
# `dir` holds a package.json that depends on it and the lockfile npm made
# for that (`npm install --package-lock-only`). Bump: edit the version, redo the
# lockfile, then fix npmDepsHash from the build error.
{
  lib,
  buildNpmPackage,
  nodejs,
}:
{
  pname,
  dir,
  npmDepsHash,
}:
let
  manifest = lib.importJSON (dir + "/package.json");
  dep = builtins.head (builtins.attrNames manifest.dependencies);
in
buildNpmPackage {
  inherit pname npmDepsHash nodejs;
  version = manifest.dependencies.${dep};
  src = dir;
  dontNpmBuild = true;

  # Link the dependency's own bins, which is what a global install puts on PATH.
  postInstall = ''
    pkgdir=$out/lib/node_modules/${manifest.name}/node_modules/${dep}
    mkdir -p $out/bin
    for bin in $(${lib.getExe nodejs} -e '
      const p = require(process.argv[1] + "/package.json");
      const b = typeof p.bin === "string" ? { [p.name.split("/").pop()]: p.bin } : (p.bin || {});
      for (const [k, v] of Object.entries(b)) console.log(k + "=" + v);
    ' "$pkgdir"); do
      name=''${bin%%=*}
      target=''${bin#*=}
      chmod +x "$pkgdir/$target"
      ln -s "$pkgdir/$target" "$out/bin/$name"
    done
  '';

  meta.mainProgram = pname;
}
