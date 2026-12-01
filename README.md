# FRANQUIA RP

Gamemode própria em Pawn para SA-MP. O código usa recursos padrão de SA-MP (incluindo PlayerTextDraws) e o plugin MySQL BlueG R41-4. A interface é original e não usa assets/código privado de outros servidores.

## Estado real do projeto

Implementado no código atual:
- Cadastro/login MySQL e carregamento/salvamento de dinheiro, saldo bancário, nível e EXP.
- HUD simples em PlayerTextDraw: nome do servidor, carteira, banco, nível, vida e colete; `/hud` mostra/oculta.
- `/ajuda`, `/saldo` e `/trabalhar` (recompensa demonstrativa com intervalo de 60 segundos).

Ainda não implementado: inventário funcional, interface de celular, HUD idêntico às imagens, banco com transferências, empregos com rotas/checkpoints, polícia/BOPE/ROTAM/SAMU/mecânicos, facções/guerras, casas/empresas, veículos/garagens/combustível, VIP/doações, administração completa, eventos e mapeamentos/interiores. A estrutura SQL não significa que essas mecânicas já funcionam.

## Requisitos

- Servidor SA-MP 0.3.7 R2 ou cliente Android compatível com SA-MP. AstroX é um cliente; a compatibilidade também depende do host/servidor e dos plugins instalados.
- Compilador Pawn e includes da versão de servidor escolhida.
- Plugin MySQL BlueG R41-4 e include `a_mysql.inc` da mesma versão.
- MySQL/MariaDB compatível.

## Instalação para teste

1. Baixe o ZIP pelo botão **Code → Download ZIP**.
2. Importe `database/schema.sql` no banco MySQL.
3. Configure host, usuário, senha e nome do banco no início do `.pwn`; não publique credenciais reais.
4. Instale o plugin MySQL correspondente ao sistema operacional do host e adicione `mysql` em `plugins` no `server.cfg`.
5. Compile `gamemodes/franquia.pwn` com `pawncc`; use a gamemode compilada `franquia.amx` no servidor.
6. Configure `gamemode0 franquia 1` (sem espaços no início da linha) e teste em servidor privado.

A base ainda não foi compilada/testada no seu host, portanto não há garantia de instalação sem erros. Compatibilidade de AstroX depende de recursos aceitos pelo cliente e de configuração correta do servidor.

## Segurança

As credenciais no código são apenas valores de exemplo. `SHA256_PassHash` é uma solução legada e esta base não está pronta para produção. Use RCON forte, usuário MySQL com permissões mínimas, faça backup e teste antes de abrir o servidor ao público.
