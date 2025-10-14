# Oficina

Aplicativo local para computador e Android, em C++ e Qt Quick para gerenciar clientes, veículos, funcionários, estoque e ordens de serviço (OS). As entradas e saídas de estoque aceitam valor unitário ou total. Para abrir uma OS, selecione o cliente e o funcionário responsável. O veículo é opcional. Uma OS pode conter apenas produtos ou incluir serviços e valores externos. Cada valor externo tem descrição e valor. Ao finalizar a OS, as peças são baixadas do estoque. O painel mostra os totais das OS filtradas por texto, período de abertura, etapa e pagamento. A etapa de atendimento e a situação do pagamento aparecem no painel de OS, nos históricos do cliente e do funcionário e no PDF da ordem. Os dados ficam em SQLite na pasta de dados do aplicativo.

Requer CMake 3.21+, C++17 e Qt 6.5+ com Quick, Quick Controls, Quick Dialogs e o driver SQLite. Os testes usam Qt Test e Qt Quick Test.

```sh
cmake -S . -B build
cmake --build build
./build/oficina
```

Para rodar os testes, use `ctest --test-dir build --output-on-failure`.

## Android

No Qt Creator, selecione o kit Qt para Android ARM64 e execute no aparelho ou no emulador. Cada instalação mantém seu próprio banco SQLite. Para exportar uma OS, escolha o destino no seletor de arquivos do Android.

Para gerar um APK de teste pela linha de comando, use kits Qt da mesma versão no computador e no Android. Defina `QT_ANDROID` e `QT_DESKTOP` com os caminhos dos kits, e `ANDROID_SDK_ROOT`, `ANDROID_NDK_ROOT` e `JAVA_HOME` conforme a versão do Qt.

```sh
"$QT_ANDROID/bin/qt-cmake" -S . -B build/android -G Ninja -DQT_HOST_PATH="$QT_DESKTOP" -DCMAKE_BUILD_TYPE=Debug
cmake --build build/android --target apk
```
