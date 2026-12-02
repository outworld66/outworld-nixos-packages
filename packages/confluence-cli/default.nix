{
  buildNpmPackage,
  fetchFromGitHub,
  lib,
}:

let
  version = "2.31.4";
in
buildNpmPackage {
  pname = "confluence-cli";
  inherit version;

  src = fetchFromGitHub {
    owner = "pchuri";
    repo = "confluence-cli";
    tag = "v${version}";
    hash = "sha256-nJWbPDOiIyEQ8krdsEmHvCiPtPikwFWDP5Kr+Z9JBek=";
  };

  npmDepsHash = "sha256-tMnORKLGtXf/EDMUEQLEJbSompbnv+QI/E3iaXEnoMw=";

  dontNpmBuild = true;

  meta = {
    description = "Command-line interface for Atlassian Confluence";
    homepage = "https://github.com/pchuri/confluence-cli";
    license = lib.licenses.mit;
    mainProgram = "confluence";
    platforms = lib.platforms.unix;
  };
}
