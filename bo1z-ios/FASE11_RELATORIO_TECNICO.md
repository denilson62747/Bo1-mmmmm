# Relatório Técnico — Fase 11: Preparação de Release ARM64, IPA Sem Assinatura (Sideload) e Codemagic (`BO1 Zombies iOS`)

**Projeto:** BO1 Zombies iOS (Adaptação Nativa ARM64 / Metal 3 — Alvo: iPhone 14 Pro / iOS 15.0+)  
**Escopo:** Diretório `/bo1z-ios/` e integração não destrutiva em `/codemagic.yaml` (projeto Android original integralmente preservado e verificado via `compile_applet`)  
**Status Real do Arquivo IPA:** **NÃO GERADO NESTE AMBIENTE (`NO_IPA_IN_LINUX`)** — Este container executa Linux `x86_64` sem `xcodebuild` ou SDK `iphoneos`. Os scripts e workflows do Codemagic (`mac_mini_m2`) estão preparados para gerar automaticamente um **IPA assinado** (`BO1ZombiesiOS.ipa`) **ou** um **IPA sem assinatura pronto para sideload** (`BO1ZombiesiOS-unsigned-sideload.ipa`) assim que executados no runner macOS da nuvem.

---

## 1. Preparação para iPhone 14 Pro (Sem Modificar Sistemas Implementados)

1. **Modos de Geração no `bo1z-ios/scripts/package_ipa.sh`:**
   - **Modo A — IPA Release ARM64 Assinado (`BO1ZombiesiOS.ipa`):** Ativado automaticamente quando existem certificado Apple válido no Keychain (`security find-identity`) e Provisioning Profile em `~/Library/MobileDevice/Provisioning Profiles/`. Extrai `UUID`, `TeamIdentifier` e `CODE_SIGN_IDENTITY`, gera `ExportOptions.plist`, executa `xcodebuild archive` (`Release`, `generic/platform=iOS`, `ARCHS=arm64`) e exporta via `xcodebuild -exportArchive`.
   - **Modo B — IPA Release ARM64 Sem Assinatura para Sideload (`BO1ZombiesiOS-unsigned-sideload.ipa`):** Ativado automaticamente como fallback (`ALLOW_UNSIGNED_FALLBACK=1`, ou forçado via `FORCE_UNSIGNED_IPA=1`) quando **não existe certificado disponível** no Codemagic:
     - Compila `BO1ZombiesiOS.app` em `Release` para `-sdk iphoneos -arch arm64` com `CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO`.
     - Remove qualquer resquício `_CodeSignature/` ou `embedded.mobileprovision` para evitar conflito na re-assinatura posterior.
     - Valida arquitetura `arm64` via `lipo -info` e `file`.
     - Empacota `Payload/BO1ZombiesiOS.app` em `BO1ZombiesiOS-unsigned-sideload.ipa` com verificação `unzip -tq`, compatível com assinatura posterior em **Sideloadly**, **AltStore**, **SideStore** ou **Xcode** (Personal Team).
2. **Pipeline Codemagic (`mac_mini_m2`) em `/codemagic.yaml` e `bo1z-ios/codemagic.yaml`:**
   - Workflow principal **`bo1z-ios-arm64-release-ipa`** configurado para `instance_type: mac_mini_m2`, `xcode: latest`, `CONFIGURATION: "Release"` e `ALLOW_UNSIGNED_FALLBACK: "1"`.
   - Workflow anterior **`bo1z-ios-arm64-build`** preservado integralmente na raiz (com backup lógico em `bo1z-ios/codemagic.root.backup.yaml`).
   - Etapa 4 tenta importar credenciais manuais (`CM_CERTIFICATE`, `CM_CERTIFICATE_PASSWORD`, `CM_PROVISIONING_PROFILE`) ou App Store Connect (`APP_STORE_CONNECT_*`); quando ausentes, registra `[AVISO]` e segue para a Etapa 5 gerar `BO1ZombiesiOS-unsigned-sideload.ipa`.
   - Etapa 6 coleta qualquer `.ipa` gerado (`cp bo1z-ios/*.ipa "$CM_BUILD_DIR/output/"`) junto com `libbo1z_engine.a` e `include/` nos artefatos (`output/*.ipa`, `bo1z-ios/*.ipa`, `output/*.a`).
3. **Sistemas Internos Preservados:**
   - Nenhum subsistema da engine (`src/*.cpp`, `include/*.h`), HUD Metal/`AVAudioEngine` (`ios_app/*`) ou código do projeto Android foi alterado nesta etapa.

---

## 2. Verificações Reais Executadas Neste Ambiente

| Verificação | Resultado Real Observado |
| :--- | :--- |
| Sintaxe `bash -n bo1z-ios/scripts/package_ipa.sh` | **Aprovado (`exit 0`)**. |
| Checagem estrutural YAML + caminhos (`/codemagic.yaml` e `bo1z-ios/codemagic.yaml`) | **Aprovado (`YAML_SIDELOAD_OK`)** — `ALLOW_UNSIGNED_FALLBACK: "1"`, `cp bo1z-ios/*.ipa`, `instance_type: mac_mini_m2`, zero tabs. *(Obs.: `PyYAML`/`ruby` ausentes no container.)* |
| Compilação ARM64 C++ (`./bo1z-ios/scripts/build_arm64_ios.sh`) | **Aprovado (`exit 0`)**: `libbo1z_engine.a` e `test_macho_abi.o` (`Mach-O 64-bit arm64 object`). |
| Execução de `./bo1z-ios/scripts/package_ipa.sh` no host Linux | **Bloqueado (`PACKAGE_IPA_EXIT=1`)**: `[ERRO] xcodebuild nao disponivel neste host (Linux/x86_64).` |
| Existência de arquivo `.ipa` em disco neste container | **Não existe (`NO_IPA_IN_LINUX`)** — nenhum `.ipa` foi declarado como gerado. |
| Preservação Android (`compile_applet`) | **Aprovado (`Build succeeded`)**. |

---

## 3. Como Emitir e Assinar no iPhone 14 Pro via Sideload (Após Rodar no Codemagic)

1. Enviar o repositório atualizado ao GitHub e disparar o workflow **`bo1z-ios-arm64-release-ipa`** no Codemagic (`mac_mini_m2`).
2. Na ausência de certificado Apple configurado no Codemagic, baixar o artefato **`BO1ZombiesiOS-unsigned-sideload.ipa`** gerado na aba *Artifacts* do Codemagic (ou **`BO1ZombiesiOS.ipa`** se os segredos de assinatura estiverem cadastrados).
3. Para instalar o IPA sem assinatura no iPhone 14 Pro via sideload:
   - **Via Sideloadly / AltStore / SideStore:** Selecionar `BO1ZombiesiOS-unsigned-sideload.ipa`, informar seu Apple ID (conta gratuita ou developer) para assinatura local do perfil com prazo de 7 dias (ou 1 ano em conta paga) e instalar diretamente no iPhone 14 Pro via cabo USB ou Wi-Fi.
   - Em *Ajustes > Geral > Gestão de VPN e Dispositivos*, confiar no certificado Apple ID utilizado antes de abrir o aplicativo.

---

## 4. Limitações Registradas

- Este ambiente Google AI Studio roda em **Linux `x86_64`**: não dispõe de `xcodebuild`, compilador Objective-C++ da Apple, compilador de shaders Metal (`metallib`) nem runner `mac_mini_m2`, impossibilitando a geração local do `.ipa` ou verificação direta em hardware `iPhone 14 Pro`.
- Nenhuma credencial Apple, senha ou arquivo proprietário da Activision foi incorporado ao projeto.
