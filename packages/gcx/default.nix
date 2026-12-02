{
  buildGoModule,
  fetchFromGitHub,
  go_1_27,
  installShellFiles,
  lib,
  stdenv,
  versionCheckHook,
}:

# gcx 1.9.1 requires go >= 1.27.3; the pinned channel's default go is older.
(buildGoModule.override { go = go_1_27; }) (finalAttrs: {
  pname = "gcx";
  version = "1.9.1";

  src = fetchFromGitHub {
    owner = "grafana";
    repo = "gcx";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ehNAONaop/2Pde2C+pxx276rY0KavgrfPPRKp/RrzmU=";
  };

  vendorHash = "sha256-heXBPlfpB6oDlrIe9O4TDrIad+N8iM4oQ7/tWWNGEKw=";

  # gcx 1.9.1 requires go >= 1.27.3; the pinned channel's default go is older.
  # The nixos-26.05 channel carries go_1_27 at 1.27.4.
  go = go_1_27;

  subPackages = [ "cmd/gcx" ];

  ldflags = [
    "-w"
    "-X=main.version=${finalAttrs.version}"
    "-X=main.commit=${finalAttrs.src.rev}"
    "-X=main.date=1970-01-01T00:00:00Z"
  ];

  __structuredAttrs = true;

  nativeBuildInputs = [ installShellFiles ];

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd gcx \
      --bash <($out/bin/gcx completion bash) \
      --fish <($out/bin/gcx completion fish) \
      --zsh <($out/bin/gcx completion zsh)
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "Grafana CLI";
    homepage = "https://github.com/grafana/gcx";
    changelog = "https://github.com/grafana/gcx/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    mainProgram = "gcx";
    platforms = [ "x86_64-linux" ];
  };
})
