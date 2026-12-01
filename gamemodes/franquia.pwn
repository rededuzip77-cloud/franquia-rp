#include <a_samp>
#include <a_mysql>

#define DIALOG_ACCOUNT  1000
#define COLOR_WHITE    0xFFFFFFFF
#define COLOR_GREEN    0x33CC66FF
#define COLOR_RED      0xE74C3CFF

// Configure estes valores localmente. Nunca envie credenciais reais ao GitHub.
#define MYSQL_HOST     "127.0.0.1"
#define MYSQL_USER     "franquia_user"
#define MYSQL_PASS     "change_me"
#define MYSQL_DATABASE "franquia_rp"

new MySQL:g_SQL;
new bool:g_LoggedIn[MAX_PLAYERS];
new g_PasswordHash[MAX_PLAYERS][65];
new g_PasswordSalt[MAX_PLAYERS][65];
new g_PlayerName[MAX_PLAYERS][MAX_PLAYER_NAME + 1];

main() {}

public OnGameModeInit()
{
    SetGameModeText("FRANQUIA RP | Base original");
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_OFF);
    UsePlayerPedAnims();
    DisableInteriorEnterExits();

    g_SQL = mysql_connect(MYSQL_HOST, MYSQL_USER, MYSQL_PASS, MYSQL_DATABASE);
    if (mysql_errno(g_SQL) != 0)
    {
        print("[FRANQUIA RP] ERRO: nao foi possivel conectar ao MySQL. Confira as credenciais e o plugin.");
        SendRconCommand("exit");
        return 1;
    }
    print("[FRANQUIA RP] Conectado ao MySQL.");
    return 1;
}

public OnGameModeExit()
{
    if (g_SQL) mysql_close(g_SQL);
    return 1;
}

public OnPlayerConnect(playerid)
{
    GetPlayerName(playerid, g_PlayerName[playerid], MAX_PLAYER_NAME + 1);
    g_LoggedIn[playerid] = false;
    TogglePlayerSpectating(playerid, true);

    new query[160];
    mysql_format(g_SQL, query, sizeof query,
        "SELECT `password_hash`, `password_salt` FROM `accounts` WHERE `name`='%e' LIMIT 1",
        g_PlayerName[playerid]);
    mysql_tquery(g_SQL, query, "OnAccountLookup", "i", playerid);
    return 1;
}

forward OnAccountLookup(playerid);
public OnAccountLookup(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_num_rows() > 0)
    {
        cache_get_value_name(0, "password_hash", g_PasswordHash[playerid], sizeof g_PasswordHash[]);
        cache_get_value_name(0, "password_salt", g_PasswordSalt[playerid], sizeof g_PasswordSalt[]);
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Login", "Digite sua senha para entrar:", "Entrar", "Sair");
    }
    else
    {
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Cadastro", "Crie uma senha para registrar sua conta:", "Cadastrar", "Sair");
    }
    return 1;
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    #pragma unused listitem
    if (dialogid != DIALOG_ACCOUNT) return 0;
    if (!response || !strlen(inputtext)) return Kick(playerid), 1;

    // Hash vazio indica que a consulta não encontrou conta; nesse caso, cadastrar.
    if (g_PasswordHash[playerid][0] == '\0')
    {
        if (strlen(inputtext) < 6 || strlen(inputtext) > 64)
        {
            ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
                "FRANQUIA RP - Cadastro", "A senha deve ter entre 6 e 64 caracteres. Tente novamente:", "Cadastrar", "Sair");
            return 1;
        }
        format(g_PasswordSalt[playerid], sizeof g_PasswordSalt[], "%d_%d_%d", gettime(), random(1000000), playerid);
        SHA256_PassHash(inputtext, g_PasswordSalt[playerid], g_PasswordHash[playerid], sizeof g_PasswordHash[]);

        new query[512];
        mysql_format(g_SQL, query, sizeof query,
            "INSERT INTO `accounts` (`name`,`password_hash`,`password_salt`) VALUES ('%e','%e','%e')",
            g_PlayerName[playerid], g_PasswordHash[playerid], g_PasswordSalt[playerid]);
        mysql_tquery(g_SQL, query, "OnAccountCreated", "i", playerid);
        return 1;
    }

    new enteredHash[65];
    SHA256_PassHash(inputtext, g_PasswordSalt[playerid], enteredHash, sizeof enteredHash);
    if (strcmp(enteredHash, g_PasswordHash[playerid], false) != 0)
    {
        ShowPlayerDialog(playerid, DIALOG_ACCOUNT, DIALOG_STYLE_PASSWORD,
            "FRANQUIA RP - Login", "Senha incorreta. Digite novamente:", "Entrar", "Sair");
        return 1;
    }
    SpawnAuthenticatedPlayer(playerid);
    return 1;
}

forward OnAccountCreated(playerid);
public OnAccountCreated(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;
    if (cache_affected_rows() != 1)
    {
        SendClientMessage(playerid, COLOR_RED, "Nao foi possivel criar a conta. O nome talvez ja esteja registrado.");
        Kick(playerid);
        return 1;
    }
    SendClientMessage(playerid, COLOR_GREEN, "Conta criada com sucesso.");
    SpawnAuthenticatedPlayer(playerid);
    return 1;
}

stock SpawnAuthenticatedPlayer(playerid)
{
    g_LoggedIn[playerid] = true;
    TogglePlayerSpectating(playerid, false);
    SetSpawnInfo(playerid, 0, 0, 1481.0, -1771.0, 18.8, 0.0, 0, 0, 0, 0, 0, 0);
    SpawnPlayer(playerid);
    SendClientMessage(playerid, COLOR_WHITE, "Bem-vindo ao FRANQUIA RP! Esta e uma base inicial em desenvolvimento.");
    return 1;
}

public OnPlayerSpawn(playerid)
{
    if (!g_LoggedIn[playerid]) return 0;
    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    g_LoggedIn[playerid] = false;
    g_PasswordHash[playerid][0] = '\0';
    g_PasswordSalt[playerid][0] = '\0';
    return 1;
}
