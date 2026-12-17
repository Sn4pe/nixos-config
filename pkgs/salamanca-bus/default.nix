{ rustPlatform, src }:

rustPlatform.buildRustPackage {
  pname = "salamanca-bus";
  version = (builtins.fromTOML (builtins.readFile "${src}/Cargo.toml")).package.version;
  inherit src;
  cargoLock.lockFile = "${src}/Cargo.lock";
  meta.mainProgram = "salbus";
}
