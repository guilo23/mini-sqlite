# mini-sqlite

[![CI](https://github.com/guilo23/mini-sqlite/actions/workflows/ci.yml/badge.svg)](https://github.com/guilo23/mini-sqlite/actions/workflows/ci.yml)

Um banco de dados de uma tabela só, escrito em C, para entender como o SQLite
guarda dados em disco.

Foi feito seguindo o tutorial [Let's Build a Simple Database](https://cstack.github.io/db_tutorial/),
de Connor Stack. A arquitetura e boa parte do código vêm de lá.

```console
$ ./db meu.db
db > insert 1 ana ana@example.com
Executed.
db > insert 2 bruno bruno@example.com
Executed.
db > select
(1, ana, ana@example.com)
(2, bruno, bruno@example.com)
Executed.
db > .exit
```

## O que ele faz

- `insert` e `select` em uma tabela fixa: `id`, `username` e `email`
- Dados gravados em arquivo, em páginas de 4 KB
- Linhas em uma B+ tree ordenada por `id`, que divide as páginas quando enchem
- Recusa de `id` repetido ou negativo e de texto longo demais
- `.btree` mostra a árvore, `.constants` os tamanhos usados e `.exit` salva e sai

## Como rodar

Precisa do GCC e do Make, no Linux ou no macOS.

```sh
git clone https://github.com/guilo23/mini-sqlite
cd mini-sqlite
make
./db meu.db
```

Os testes usam Ruby e RSpec:

```sh
gem install rspec
make test
```

## Como funciona

| Arquivo | Papel |
| --- | --- |
| `input.c` | Lê os comandos, valida e executa |
| `table.c` | Abre e fecha o banco e percorre as linhas com um cursor |
| `btree.c` | Busca, inserção e divisão das páginas |
| `pager.c` | Lê e grava as páginas do arquivo, com cache em memória |

Cada folha guarda até 13 linhas e aponta para a próxima, e por isso o `select`
percorre tudo em ordem sem voltar à raiz.

## Limitações

- Não há `update`, `delete`, `where` nem outras tabelas.
- O arquivo vai até 100 páginas. Ao passar disso, o programa encerra.
- Os dados só vão para o disco no `.exit`. Se o programa parar antes, o que foi
  inserido na sessão se perde.

## Licença

[MIT](LICENSE)
