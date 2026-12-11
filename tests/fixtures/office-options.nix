# Anonymous, pure input for evaluation and CI. Never use switch with it.
(import ./local-options.nix) // {
  isDesktop = true;
  pcType = "office_pc";
}
