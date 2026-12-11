{
  lib,
  system,
  stdenvNoCC,
  fetchurl,
  gnutar,
}:
let
  # 公式のinstall.shと同じリリースサーバーからマニフェストを取得し、
  # バージョン・URL・SHA-512を固定してダウンロードする。
  # マニフェスト: https://antigravity.google/cli/install.sh を参照。
  # 更新時は各platformのマニフェストのversionを確認し、version・url・hashを揃えて変更する。
  base = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.28-5974023193100288";
  assets =
    {
      "x86_64-linux" = {
        url = "${base}/linux-x64/cli_linux_x64.tar.gz";
        sha512 = "ARQ3kDovbs2R562EcwqGAUKa4UPv29P/4YeBR2dL1dCDppLWr1Mk3YW7gYBtfnjerPC5eyyyTlp1cRaZWX68EQ==";
      };
      "aarch64-linux" = {
        url = "${base}/linux-arm/cli_linux_arm64.tar.gz";
        sha512 = "HjjA69Bq9gGApZZruuFUZ5uW3RUyy5DiyoEspLjwrejO59L8gagDhCS+rdP1V7/cm39p25up/mKAaxaTJvmNFg==";
      };
      "x86_64-darwin" = {
        url = "${base}/darwin-x64/cli_mac_x64.tar.gz";
        sha512 = "bqGJFOG4YkCnXTaRPio/nXt5FETFNf94UaPsUMYL3HYj2EQFZZa4FE4QAH2xFidGvFKdK2jVDc9QsrkvQqCGlA==";
      };
      "aarch64-darwin" = {
        url = "${base}/darwin-arm/cli_mac_arm64.tar.gz";
        sha512 = "sr6ek/A7VlbEwQPrEj3+6otWuLaElI8TXh1S7fF09itbY82yQxMXFGegloc5y4PT28XVXzyCqkm3TUYBkQ04LQ==";
      };
    };
  asset = assets.${system} or (
    throw "antigravity-cli: unsupported system ${system} (supported: x86_64-linux, aarch64-linux, x86_64-darwin, aarch64-darwin)"
  );
in
stdenvNoCC.mkDerivation {
  pname = "antigravity-cli";
  version = "1.5.28";

  src = fetchurl { inherit (asset) url; sha512 = "sha512-${asset.sha512}"; };

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ gnutar ];

  installPhase = ''
    runHook preInstall
    # アーカイブにはantigravityバイナリ1つのみ。agyとして配置する。
    ${gnutar}/bin/tar xzf "$src"
    mkdir -p $out/bin
    mv antigravity $out/bin/agy
    runHook postInstall
  '';

  meta = {
    description = "Google Antigravity CLI - Antigravity agent harness in your terminal";
    homepage = "https://antigravity.google/product/antigravity-cli/";
    sourceProvenance = [ "sourceFromNetwork" ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
    license = lib.licenses.unfree;
  };
}
