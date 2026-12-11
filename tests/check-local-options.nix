let
  validate = import ../lib/validate-options.nix;
  good = import ./fixtures/local-options.nix;
  succeeds = value: (builtins.tryEval (builtins.deepSeq (validate value) true)).success;
  # pcTypeを省略した場合はprivate_pcが既定
  noPcType = removeAttrs good [ "pcType" ];
  withOffice = good // { pcType = "office_pc"; };
  defaultPcType = (validate noPcType).pcType;
  officePcType = (validate withOffice).pcType;
in
assert succeeds good;
assert succeeds (good // { isDesktop = true; system = "aarch64-darwin"; });
assert succeeds (good // { pcType = "office_pc"; });
assert defaultPcType == "private_pc";
assert officePcType == "office_pc";
assert !(succeeds null);
assert !(succeeds { isDesktop = false; });
assert !(succeeds (good // { username = ""; }));
assert !(succeeds (good // { username = "  "; }));
assert !(succeeds (good // { username = 1; }));
assert !(succeeds (good // { isDesktop = "true"; }));
assert !(succeeds (good // { pcType = "work_pc"; }));
assert !(succeeds (good // { system = "invalid"; }));
true
