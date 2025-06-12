# Oficina

Aplicativo local em C++ e Qt Quick para gerenciar clientes, veículos, funcionários, estoque e ordens de serviço (OS). As entradas e saídas de estoque aceitam valor unitário ou total. Uma OS pode conter apenas produtos. Ao finalizá-la, as quantidades são baixadas do estoque. A etapa de atendimento e a situação do pagamento aparecem no painel de OS, no histórico do funcionário e no PDF da ordem. Os dados ficam em SQLite na pasta de dados do aplicativo.

Requer CMake 3.21+, C++17 e Qt 6.5+ com Quick, Quick Controls, Quick Dialogs e o driver SQLite. Os testes usam Qt Test e Qt Quick Test.

```sh
cmake -S . -B build
cmake --build build
./build/oficina
```

Para rodar os testes, use `ctest --test-dir build --output-on-failure`.
