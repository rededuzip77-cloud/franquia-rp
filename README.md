# FRANQUIA RP

Gamemode original em Pawn para SA-MP 0.3.7, com MySQL. Projeto autoral de roleplay; não copia código nem arquivos privados de outros servidores.

## O que está implementado agora

- Conexão MySQL usando BlueG MySQL R41-4 (`a_mysql`)
- Cadastro e login por nome de jogador, com estado explícito e proteção de callbacks atrasados
- Hash e salt de senha usando `SHA256_PassHash`
- Carregamento e salvamento de nível, experiência, dinheiro, banco, emprego, organização e nível admin
- Comandos iniciais `/ajuda`, `/saldo` e `/trabalhar` (este último é demonstrativo e não é um emprego completo)
- Schema inicial para contas, organizações, empregos, casas, empresas, veículos, inventário, celular, VIP, territórios, punições e transações

## O que ainda NÃO está implementado

As tabelas SQL são apenas estrutura para desenvolvimento: elas não significam que os sistemas estejam funcionando dentro do jogo. Ainda faltam a lógica e testes para banco/transferências, empregos reais, polícia/BOPE/ROTAM/SAMU/mecânicos, facções e guerras, propriedades e aluguel, veículos/garagens/combustível/concessionária, celular/GPS, VIP/doações, comandos admin, inventário/comércio, eventos, HUD e mapeamentos/interiores para as três cidades.

## Dependências

- Servidor SA-MP 0.3.7 R2 (ou open.mp com adaptações)
- Compilador Pawn compatível e includes SA-MP
- Plugin MySQL BlueG R41-4 com `a_mysql.inc` da mesma versão
- MySQL 5.7+ ou MariaDB compatível

## Instalação

1. Baixe o ZIP usando **Code → Download ZIP** no GitHub.
2. Importe `database/schema.sql` no MySQL.
3. Configure credenciais locais no topo de `gamemodes/franquia.pwn` — não publique senhas reais.
4. Copie os plugins e includes compatíveis para as pastas da sua instalação SA-MP.
5. Compile `gamemodes/franquia.pwn` com `pawncc` e configure `server.cfg.example` como `server.cfg`.
6. Inicie em ambiente local e confira o log do servidor e do MySQL. Não abra para público antes dos testes.

Se já importou o schema anterior, faça backup antes de atualizar a tabela `accounts`: `CREATE TABLE IF NOT EXISTS` não adiciona colunas a uma tabela antiga. Em ambiente de teste, recriar o banco é a opção simples; em produção, faça uma migração com `ALTER TABLE` e backup.

## Segurança e limitações

`SHA256_PassHash` não é um algoritmo moderno de derivação de senha como Argon2id ou bcrypt. Esta base é demonstrativa; para produção, revise o armazenamento de senhas, a configuração do plugin e o host. Use usuário MySQL dedicado com permissões mínimas.

O repositório não contém executáveis de servidor, plugin MySQL nem credenciais. A compilação e execução precisam ser verificadas no ambiente SA-MP alvo; não afirmamos compatibilidade testada até essa verificação acontecer.
