_final: prev: {
  # nh (>=4.5.2, nixos-26.11) dropped its nix-output-monitor build input, so
  # there's nothing left for nh to override onto here.
  nix-output-monitor = prev.nix-output-monitor.override {
    extraComposeFunctions = [
      (prev.haskell.lib.compose.appendPatch ./nix-output-monitor-pr321.patch)
    ];
  };
}
