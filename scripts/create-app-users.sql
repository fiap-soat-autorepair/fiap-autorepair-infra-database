-- Cria (ou atualiza a senha de) os usuários de aplicação de um banco. Idempotente.
-- Executado pelo pipeline em cada banco, depois do terraform apply, com o login de administrador.
-- Variáveis (sqlcmd): ApiUser, ApiPassword, AuthUser, AuthPassword.
--
-- Usuários contidos no banco (sem login no master): cada banco tem os seus, e apagar o banco
-- apaga os usuários junto.

IF DATABASE_PRINCIPAL_ID('$(ApiUser)') IS NULL
    CREATE USER [$(ApiUser)] WITH PASSWORD = '$(ApiPassword)';
ELSE
    ALTER USER [$(ApiUser)] WITH PASSWORD = '$(ApiPassword)';

ALTER ROLE db_datareader ADD MEMBER [$(ApiUser)];
ALTER ROLE db_datawriter ADD MEMBER [$(ApiUser)];

-- Sem papel nenhum: o SELECT em dbo.Customers (Id, Document, IsActive) é concedido pelo
-- db/init.sql da API, que é dono do schema e roda depois deste script.
IF DATABASE_PRINCIPAL_ID('$(AuthUser)') IS NULL
    CREATE USER [$(AuthUser)] WITH PASSWORD = '$(AuthPassword)';
ELSE
    ALTER USER [$(AuthUser)] WITH PASSWORD = '$(AuthPassword)';
