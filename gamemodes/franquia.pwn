#include <a_samp>
#include <a_mysql>

#define DIALOG_ACCOUNT  1000
#define COLOR_WHITE     0xFFFFFFFF
#define COLOR_GREEN     0x33CC66FF
#define COLOR_RED       0xE74C3CFF
#define COLOR_YELLOW    0xF1C40FFF

#define ACCOUNT_NONE       0
#define ACCOUNT_LOOKUP     1
#define ACCOUNT_REGISTER   2
#define ACCOUNT_LOGIN      3
#define ACCOUNT_CREATING   4
#define ACCOUNT_LOGGED_IN  5

#define HUD_UPDATE_MS 1000
#define MYSQL_HOST     "127.0.0.1"
#define MYSQL_USER     "franquia_user"
#define MYSQL_PASS     "change_me"
#define MYSQL_DATABASE "franquia_rp"

new MySQL:g_SQL;
new g_AccountState[MAX_PLAYERS];
new g_Session[MAX_PLAYERS];
new g_Cash[MAX_PLAYERS];
new g_Bank[MAX_PLAYERS];
new g_Level[MAX_PLAYERS];
new g_Experience[MAX_PLAYERS];
new g_PasswordHash[MAX_PLAYERS][65];
new g_PasswordSalt[MAX_PLAYERS][65];
new g_PlayerName[MAX_PLAYERS][MAX_PLAYER_NAME + 1];
new PlayerText:g_HudText[MAX_PLAYERS];
new bool:g_HudEnabled[MAX_PLAYERS];
new g_HudTimer;

main() {}

public OnGameModeInit()
{
    SetGameModeText("FRANQUIA RP | Roleplay");
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_OFF);
    UsePlayerPedAnims();
    DisableInteriorEnterExits();
    SetWorldTime(12);
    SetWeather(10);

    g_SQL = mysql_connect(MYSQL_HOST, MYSQL_USER, MYSQL_PASS, MYSQL_DATABASE);
    if (mysql_errno(g_SQL) != 0)
    {
        print("[FRANQUIA RP] ERRO: conexao MySQL falhou. Confira o plugin, o banco e as credenciais.");
        SendRconCommand("exit");
        return 1;
    }

    g_HudTimer = SetTimer("UpdatePlayerHUDs", HUD_UPDATE_MS, true);
    print("[FRANQUIA RP] MySQL conectado. Base e HUD inicial carregados.");
    return 1;
}

public OnGameModeExit()
{
    if (g_HudTimer) KillTimer(g_HudTimer);
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        DestroyPlayerHUD(playerid);
    }
    mysql_close(g_SQL);
    return 1;
}

public OnPlayerConnect(playerid)
{
    g_Session[playerid]++;
    g_AccountState[playerid] = ACCOUNT_LOOKUP;
    g_PasswordHash[playerid][0] = EOS;
    g_PasswordSalt[playerid][0] = EOS;
    g_Cash[playerid] = 500;
    g_Bank[playerid] = 0;
    g_Level[playerid] = 1;
    g_Experience[playerid] = 0;
    g_HudText[playerid] = PlayerText:INVALID_TEXT_DRAW;
    g_HudEnabled[playerid] = true;

    GetPlayerName(playerid, g_PlayerName[playerid], MAX_PLAYER_NAME + 1);
    TogglePlayerSpectating(playerid, true);

    new query[160];
    mysql_format(g_SQL, query, sizeof query,
        "SELECT `password_hash`, `password_salt` FROM `accounts` WHERE `name`='%e' LIMIT 1",
        g_PlayerName[playerid]);
    mysql_tquery(g_SQL, query, "OnAccountLookup", "ii", playerid, g_Session[playerid]);
    return 1;
}

forward OnAccountLookup(playerid, session);
public OnAccountLookup(playerid, session)
{
    if (!IsPlayerConnected(playerid) || g_Session[playerid] != session) return 1;
    if (cache_num_rows() > 0)
    {
        cache_get_value_name(0, "password_hash", g_PasswordHash[playerid], sizeof(g_PasswordHash[]));
        cache_get_value_name(0, "password_salt", g_PasswordSalt[playerid], sizeof(g_PasswordSalt[]));
        g_AccountState[playerid] = ACCOUNT_LOGIN;
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Login", "Digite sua senha para entrar:", "Entrar", "Sair");
    }
    else
    {
        g_AccountState[playerid] = ACCOUNT_REGISTER;
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Cadastro", "Crie uma senha (6 a 64 caracteres):", "Cadastrar", "Sair");
    }
    return 1;
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    #pragma unused listitem
    if (dialogid != DIALOG_ACCOUNT) return 0;
    if (!response)
    {
        Kick(playerid);
        return 1;
    }

    if (g_AccountState[playerid] == ACCOUNT_REGISTER)
    {
        if (strlen(inputtext) < 6 || strlen(inputtext) > 64)
        {
            ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
                "FRANQUIA RP - Cadastro", "A senha deve ter entre 6 e 64 caracteres:", "Cadastrar", "Sair");
            return 1;
        }
        format(g_PasswordSalt[playerid], sizeof(g_PasswordSalt[]), "%d_%d_%d_%d",
            gettime(), random(1000000), playerid, g_Session[playerid]);
        SHA256_PassHash(inputtext, g_PasswordSalt[playerid], g_PasswordHash[playerid], sizeof(g_PasswordHash[]));

        new query[512];
        mysql_format(g_SQL, query, sizeof query,
            "INSERT INTO `accounts` (`name`,`password_hash`,`password_salt`) VALUES ('%e','%e','%e')",
            g_PlayerName[playerid], g_PasswordHash[playerid], g_PasswordSalt[playerid]);
        g_AccountState[playerid] = ACCOUNT_CREATING;
        mysql_tquery(g_SQL, query, "OnAccountCreated", "ii", playerid, g_Session[playerid]);
        return 1;
    }

    if (g_AccountState[playerid] == ACCOUNT_LOGIN)
    {
        new enteredHash[65];
        SHA256_PassHash(inputtext, g_PasswordSalt[playerid], enteredHash, sizeof(enteredHash));
        if (strcmp(enteredHash, g_PasswordHash[playerid], false) != 0)
        {
            ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
                "FRANQUIA RP - Login", "Senha incorreta. Digite novamente:", "Entrar", "Sair");
            return 1;
        }
        LoadPlayerData(playerid);
    }
    return 1;
}

forward OnAccountCreated(playerid, session);
public OnAccountCreated(playerid, session)
{
    if (!IsPlayerConnected(playerid) || g_Session[playerid] != session) return 1;
    if (cache_affected_rows() != 1)
    {
        SendClientMessage(playerid, COLOR_RED, "Falha ao criar conta; confira o nome e o banco MySQL.");
        Kick(playerid);
        return 1;
    }
    SendClientMessage(playerid, COLOR_GREEN, "Conta criada com sucesso.");
    LoadPlayerData(playerid);
    return 1;
}

stock LoadPlayerData(playerid)
{
    new query[192];
    mysql_format(g_SQL, query, sizeof query,
        "SELECT `id`,`level`,`experience`,`cash`,`bank` FROM `accounts` WHERE `name`='%e' LIMIT 1",
        g_PlayerName[playerid]);
    mysql_tquery(g_SQL, query, "OnPlayerDataLoaded", "ii", playerid, g_Session[playerid]);
    return 1;
}

forward OnPlayerDataLoaded(playerid, session);
public OnPlayerDataLoaded(playerid, session)
{
    if (!IsPlayerConnected(playerid) || g_Session[playerid] != session) return 1;
    if (cache_num_rows() == 0)
    {
        SendClientMessage(playerid, COLOR_RED, "Nao foi possivel carregar a conta.");
        Kick(playerid);
        return 1;
    }

    new accountID;
    cache_get_value_name_int(0, "id", accountID);
    cache_get_value_name_int(0, "level", g_Level[playerid]);
    cache_get_value_name_int(0, "experience", g_Experience[playerid]);
    cache_get_value_name_int(0, "cash", g_Cash[playerid]);
    cache_get_value_name_int(0, "bank", g_Bank[playerid]);
    SetPVarInt(playerid, "fr_account_id", accountID);

    g_AccountState[playerid] = ACCOUNT_LOGGED_IN;
    TogglePlayerSpectating(playerid, false);
    SetSpawnInfo(playerid, 0, 0, 1481.0, -1771.0, 18.8, 0.0, 0, 0, 0, 0, 0, 0);
    SpawnPlayer(playerid);
    SendClientMessage(playerid, COLOR_WHITE, "Bem-vindo ao FRANQUIA RP. Use /ajuda e /hud.");
    return 1;
}

stock SavePlayerData(playerid)
{
    if (g_AccountState[playerid] != ACCOUNT_LOGGED_IN) return 0;
    new query[256];
    mysql_format(g_SQL, query, sizeof query,
        "UPDATE `accounts` SET `level`=%d,`experience`=%d,`cash`=%d,`bank`=%d WHERE `id`=%d",
        g_Level[playerid], g_Experience[playerid], g_Cash[playerid], g_Bank[playerid],
        GetPVarInt(playerid, "fr_account_id"));
    mysql_tquery(g_SQL, query);
    return 1;
}

stock DestroyPlayerHUD(playerid)
{
    if (g_HudText[playerid] != PlayerText:INVALID_TEXT_DRAW)
    {
        PlayerTextDrawDestroy(playerid, g_HudText[playerid]);
        g_HudText[playerid] = PlayerText:INVALID_TEXT_DRAW;
    }
    return 1;
}

stock CreatePlayerHUD(playerid)
{
    DestroyPlayerHUD(playerid);
    g_HudText[playerid] = PlayerTextDrawCreate(playerid, 497.0, 90.0, "FRANQUIA RP");
    PlayerTextDrawAlignment(playerid, g_HudText[playerid], 2);
    PlayerTextDrawBackgroundColor(playerid, g_HudText[playerid], 0x000000AA);
    PlayerTextDrawFont(playerid, g_HudText[playerid], 2);
    PlayerTextDrawLetterSize(playerid, g_HudText[playerid], 0.22, 1.15);
    PlayerTextDrawColor(playerid, g_HudText[playerid], COLOR_WHITE);
    PlayerTextDrawSetOutline(playerid, g_HudText[playerid], 1);
    PlayerTextDrawUseBox(playerid, g_HudText[playerid], 1);
    PlayerTextDrawBoxColor(playerid, g_HudText[playerid], 0x171717BB);
    PlayerTextDrawTextSize(playerid, g_HudText[playerid], 610.0, 0.0);
    if (g_HudEnabled[playerid]) PlayerTextDrawShow(playerid, g_HudText[playerid]);
    UpdatePlayerHUD(playerid);
    return 1;
}

stock UpdatePlayerHUD(playerid)
{
    if (!IsPlayerConnected(playerid) || g_AccountState[playerid] != ACCOUNT_LOGGED_IN
        || g_HudText[playerid] == PlayerText:INVALID_TEXT_DRAW) return 0;

    new Float:health, Float:armour, text[128];
    GetPlayerHealth(playerid, health);
    GetPlayerArmour(playerid, armour);
    format(text, sizeof text, "FRANQUIA RP  |  $%d  |  Banco: $%d  |  Nivel: %d  |  HP: %0.0f  Colete: %0.0f",
        g_Cash[playerid], g_Bank[playerid], g_Level[playerid], health, armour);
    PlayerTextDrawSetString(playerid, g_HudText[playerid], text);
    return 1;
}

forward UpdatePlayerHUDs();
public UpdatePlayerHUDs()
{
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        UpdatePlayerHUD(playerid);
    }
    return 1;
}

public OnPlayerSpawn(playerid)
{
    if (g_AccountState[playerid] != ACCOUNT_LOGGED_IN) return 0;
    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    ResetPlayerMoney(playerid);
    GivePlayerMoney(playerid, g_Cash[playerid]);
    CreatePlayerHUD(playerid);
    return 1;
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    if (g_AccountState[playerid] != ACCOUNT_LOGGED_IN)
    {
        SendClientMessage(playerid, COLOR_RED, "Entre na conta antes de usar comandos.");
        return 1;
    }
    if (!strcmp(cmdtext, "/hud", true))
    {
        g_HudEnabled[playerid] = !g_HudEnabled[playerid];
        if (g_HudEnabled[playerid])
        {
            if (g_HudText[playerid] == PlayerText:INVALID_TEXT_DRAW) CreatePlayerHUD(playerid);
            else PlayerTextDrawShow(playerid, g_HudText[playerid]);
            SendClientMessage(playerid, COLOR_GREEN, "HUD ativado.");
        }
        else
        {
            if (g_HudText[playerid] != PlayerText:INVALID_TEXT_DRAW) PlayerTextDrawHide(playerid, g_HudText[playerid]);
            SendClientMessage(playerid, COLOR_YELLOW, "HUD ocultado.");
        }
        return 1;
    }
    if (!strcmp(cmdtext, "/ajuda", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW, "Comandos disponiveis: /ajuda, /hud, /saldo, /trabalhar");
        return 1;
    }
    if (!strcmp(cmdtext, "/saldo", true))
    {
        new message[96];
        format(message, sizeof message, "Carteira: $%d | Banco: $%d | Nivel: %d | EXP: %d",
            g_Cash[playerid], g_Bank[playerid], g_Level[playerid], g_Experience[playerid]);
        SendClientMessage(playerid, COLOR_WHITE, message);
        UpdatePlayerHUD(playerid);
        return 1;
    }
    if (!strcmp(cmdtext, "/trabalhar", true))
    {
        new now = gettime();
        new lastWork = GetPVarInt(playerid, "fr_last_work");
        if (lastWork > 0 && now - lastWork < 60)
        {
            SendClientMessage(playerid, COLOR_RED, "Espere 60 segundos entre tarefas.");
            return 1;
        }
        SetPVarInt(playerid, "fr_last_work", now);
        g_Cash[playerid] += 100;
        g_Experience[playerid]++;
        GivePlayerMoney(playerid, 100);
        SavePlayerData(playerid);
        UpdatePlayerHUD(playerid);
        SendClientMessage(playerid, COLOR_GREEN, "Tarefa demonstrativa: recebeu $100 e 1 EXP.");
        return 1;
    }
    return 0;
}

public OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    SavePlayerData(playerid);
    DestroyPlayerHUD(playerid);
    g_Session[playerid]++;
    g_AccountState[playerid] = ACCOUNT_NONE;
    g_PasswordHash[playerid][0] = EOS;
    g_PasswordSalt[playerid][0] = EOS;
    g_PlayerName[playerid][0] = EOS;
    DeletePVar(playerid, "fr_account_id");
    DeletePVar(playerid, "fr_last_work");
    return 1;
}
