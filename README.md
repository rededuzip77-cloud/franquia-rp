# FRANQUIA RP

Base inicial de uma gamemode original de roleplay para SA-MP 0.3.7, escrita em Pawn e preparada para MySQL. O projeto é inspirado em sistemas comuns de servidores RP; não contém código ou arquivos privados de outros servidores.

> **Importante:** este repositório é um começo funcional, não uma GM completa com todos os sistemas anunciados. Login/cadastro MySQL e estrutura inicial estão incluídos. Empregos, organizações, casas, veículos, celular, VIP, inventário, HUD e demais recursos ainda precisam ser implementados e testados por etapas.

## Requisitos

- Servidor SA-MP 0.3.7 R2 (ou open.mp, após adaptação)
- Compilador Pawn compatível com SA-MP
- Plugin MySQL BlueG R41-4 e o include `a_mysql.inc` correspondente
- MySQL 5.7+ ou MariaDB compatível

## Instalação

1. Baixe o ZIP pelo botão **Code → Download ZIP** ou use o link de download do GitHub.
2. Copie `gamemodes/franquia.pwn` para a pasta `gamemodes` do servidor.
3. Instale o plugin MySQL e o include correspondente ao R41-4.
4. Edite as credenciais no início de `gamemodes/franquia.pwn` antes de compilar. Não publique credenciais reais no GitHub.
5. Importe `database/schema.sql` no MySQL.
6. Compile `franquia.pwn` com `pawncc` e configure `server.cfg.example` como `server.cfg`.
7. Inicie o servidor localmente e teste cadastro/login antes de liberar acesso público.

## Segurança

A senha é armazenada como hash SHA-256 com salt usando o native `SHA256_PassHash`; isso evita armazenar a senha em texto puro, mas não equivale a um algoritmo moderno de derivação de senha como Argon2id/bcrypt. Para um servidor público, use uma solução de hash apropriada e revise a segurança do plugin, do banco e do host. Use um usuário MySQL dedicado com permissões mínimas.

Nunca envie sua senha do banco, token ou senha de hospedagem em mensagens ou commits.

## Estado do projeto

- [x] Estrutura inicial e documentação
- [x] Conexão MySQL e fluxo básico de cadastro/login
- [ ] Persistência completa de personagem e economia
- [ ] Empregos, organizações e facções
- [ ] Casas, empresas, veículos e garagens
- [ ] Banco, celular, inventário e comércio
- [ ] VIP, administração, eventos, HUD e mapeamentos
- [ ] Testes de compilação e integração no ambiente de destino

Contribuições devem manter código original e documentar dependências e testes.
