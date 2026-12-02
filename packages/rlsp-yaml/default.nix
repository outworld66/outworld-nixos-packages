{
  lib,
  rust_1_98,
  fetchCrate,
}:

# rlsp-yaml 0.14.0 requires rustc >= 1.98; the pinned channel carries 1.95.
rust_1_98.packages.stable.rustPlatform.buildRustPackage rec {
  pname = "rlsp-yaml";
  version = "0.14.0";

  src = fetchCrate {
    inherit pname version;
    hash = "sha256-jE++maniV/vcQFXDk6frCrYj6DqaZDLF6pEG/+qWrz0=";
  };

  cargoHash = "sha256-idDSE3T4V1WpD2zSb0o9ymcvdNa1w+elolp8ZXEWFmw=";

  # The crate archive excludes git-only conformance fixtures; its test targets
  # consequently trip the upstream `-D warnings` policy during a crates.io build.
  doCheck = false;

  meta = {
    description = "Fast, schema-aware YAML language server";
    homepage = "https://github.com/chdalski/rlsp";
    license = lib.licenses.mit;
    mainProgram = "rlsp-yaml";
  };
}
