-- =====================================================================
-- SMProfileDB - Script Unico Completo para Apresentacao
-- Cria o banco, tabelas, triggers e popula Grupos, Comebacks (com capas
-- reais) e Albuns Fisicos / Lightsticks (com FotoProduto).
-- Seguro para rodar em banco novo ou atualizar um banco ja existente.
-- =====================================================================

IF DB_ID('SMProfileDB') IS NULL
BEGIN
    CREATE DATABASE SMProfileDB;
END
GO

USE SMProfileDB;
GO

-- =====================================================================
-- 1. TABELAS
-- =====================================================================

IF OBJECT_ID('dbo.Usuario', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Usuario (
        IdUsuario INT IDENTITY(1, 1) PRIMARY KEY,
        Nome      VARCHAR(100) NOT NULL,
        Email     VARCHAR(50)  NOT NULL UNIQUE,
        Senha     VARCHAR(255) NOT NULL,
        Ativo     BIT          NOT NULL DEFAULT 1
    );
END
GO

IF OBJECT_ID('dbo.Grupo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Grupo (
        IdGrupo      INT IDENTITY(1, 1) PRIMARY KEY,
        NomeGrupo    VARCHAR(50)  NOT NULL UNIQUE,
        TipoGrupo    VARCHAR(20)  NOT NULL,
        Membros      VARCHAR(MAX) NOT NULL,
        DataDebut    DATE         NOT NULL
            CHECK (YEAR(DataDebut) BETWEEN 1995 AND YEAR(GETDATE())),
        Descricao    VARCHAR(MAX) NOT NULL,
        LogoUrl      VARCHAR(MAX) NULL,
        SpotifyUrl   VARCHAR(255) NULL,
        InstagramUrl VARCHAR(255) NULL,
        AtivoGrupo   BIT          NOT NULL DEFAULT 1
    );
END
GO

IF OBJECT_ID('dbo.Comeback', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Comeback (
        IdComeback     INT IDENTITY(1, 1) PRIMARY KEY,
        Titulo         VARCHAR(100) NOT NULL,
        TitleTrack     VARCHAR(MAX) NOT NULL,
        DataLancamento DATE         NOT NULL,
        MusicVideo     VARCHAR(MAX) NULL,
        Capa           VARCHAR(MAX) NULL
    );
END
GO

IF OBJECT_ID('dbo.AlbumFisico', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.AlbumFisico (
        IdAlbumFisico INT IDENTITY(1, 1) PRIMARY KEY,
        IdComeback    INT          NULL,
        IdGrupo       INT          NOT NULL,
        Versao        VARCHAR(100) NOT NULL,
        FotoProduto   VARCHAR(MAX) NULL,
        CONSTRAINT FK_ComebackAlbumFisico
            FOREIGN KEY (IdComeback) REFERENCES dbo.Comeback(IdComeback),
        CONSTRAINT FK_GrupoAlbumFisico
            FOREIGN KEY (IdGrupo) REFERENCES dbo.Grupo(IdGrupo)
    );
END
ELSE
BEGIN
    IF COL_LENGTH('dbo.AlbumFisico', 'FotoProduto') IS NULL
        ALTER TABLE dbo.AlbumFisico ADD FotoProduto VARCHAR(MAX) NULL;

    IF COLUMNPROPERTY(OBJECT_ID('dbo.AlbumFisico'), 'IdComeback', 'AllowsNull') = 0
        ALTER TABLE dbo.AlbumFisico ALTER COLUMN IdComeback INT NULL;
END
GO

-- =====================================================================
-- 2. TRIGGERS DE SOFT DELETE
-- =====================================================================

IF OBJECT_ID('dbo.TR_UsuarioSoftDelete', 'TR') IS NULL
    EXEC('
        CREATE TRIGGER dbo.TR_UsuarioSoftDelete
        ON dbo.Usuario
        INSTEAD OF DELETE
        AS
        BEGIN
            UPDATE dbo.Usuario
            SET Ativo = 0
            WHERE IdUsuario IN (SELECT IdUsuario FROM deleted);
        END
    ');
GO

IF OBJECT_ID('dbo.TR_GrupoSoftDelete', 'TR') IS NULL
    EXEC('
        CREATE TRIGGER dbo.TR_GrupoSoftDelete
        ON dbo.Grupo
        INSTEAD OF DELETE
        AS
        BEGIN
            UPDATE dbo.Grupo
            SET AtivoGrupo = 0
            WHERE IdGrupo IN (SELECT IdGrupo FROM deleted);
        END
    ');
GO

-- Nota sobre Usuario:
-- A API cria automaticamente o admin padrao (anacarol@email.com / admin123)
-- com hash BCrypt na inicializacao quando a tabela Usuario estiver vazia.
-- Nao insira senhas com SHA2_256 aqui, pois o AuthController valida via BCrypt.

-- =====================================================================
-- 3. GRUPOS / ARTISTAS (24 ARTISTAS)
-- =====================================================================

MERGE dbo.Grupo AS target
USING (VALUES
    ('aespa', 'Girl Group', 'Karina, Giselle, Winter, Ningning', '2020-11-17',
     'O aespa (에스파) é um girl group sul-coreano pioneiro, reconhecido por introduzir o conceito de "metaverso" no K-pop. A premissa central do grupo baseia-se na coexistência entre o mundo real e o mundo virtual.'),
    ('Red Velvet', 'Girl Group', 'Irene, Seulgi, Wendy, Joy, Yeri', '2014-08-01',
     'O Red Velvet (레드벨벳) é um girl group sul-coreano conhecido por sua dualidade conceitual única entre o lado Red (pop vibrante) e o lado Velvet (R&B e jazz).'),
    ('EXO', 'Boy Group', 'Xiumin, Suho, Lay, Baekhyun, Chen, Chanyeol, D.O., Kai, Sehun', '2012-04-08',
     'O EXO (엑소) é um dos boy groups mais influentes da terceira geração do K-pop, referência em R&B contemporâneo, pop orquestral e vocais poderosos.'),
    ('NCT 127', 'Boy Group', 'Taeil, Johnny, Taeyong, Yuta, Doyoung, Jaehyun, Jungwoo, Mark, Haechan', '2016-07-07',
     'O NCT 127 (엔시티 127) é a subunidade baseada em Seul do projeto Neo Culture Technology, famosa pelo som experimental Neo.'),
    ('SHINee', 'Boy Group', 'Onew, Jonghyun, Key, Minho, Taemin', '2008-05-25',
     'O SHINee (샤이니) é um grupo lendário da segunda geração reconhecido pela excelência vocal ao vivo e coreografias sincronizadas.'),
    ('Girls'' Generation', 'Girl Group', 'Taeyeon, Sunny, Tiffany, Hyoyeon, Yuri, Sooyoung, Yoona, Seohyun', '2007-08-05',
     'Conhecidas como o Girl Group da Nação (SNSD), ajudaram a globalizar a Onda Hallyu com hits como Gee e Genie.'),
    ('NCT DREAM', 'Boy Group', 'Mark, Renjun, Jeno, Haechan, Jaemin, Chenle, Jisung', '2016-08-25',
     'Terceira subunidade do NCT com proposta voltada à juventude, esperança e amadurecimento musical.'),
    ('WayV', 'Boy Group', 'Kun, Ten, Winwin, Xiaojun, Hendery, Yangyang', '2019-01-17',
     'Subunidade chinesa do projeto NCT voltada para o mercado global e mandarim, conhecida por estética cinematográfica.'),
    ('RIIZE', 'Boy Group', 'Shotaro, Eunseok, Sungchan, Wonbin, Sohee, Anton', '2023-09-04',
     'Boy group da 5ª geração com o gênero autoral Emotional Pop.'),
    ('NCT WISH', 'Boy Group', 'Sion, Riku, Yushi, Jaehee, Ryo, Sakuya', '2024-02-21',
     'Unidade final da expansão do NCT atuando na Coreia e no Japão com identidade jovem e otimista.'),
    ('Hearts2Hearts', 'Girl Group', 'Carmen, Jiwoo, Yuha, Stella, Juun, A-na, Ian, Ye-on', '2025-02-24',
     'Girl group de oito integrantes que estreou em 2025 com melodias sonhadoras e estética emocional.'),
    ('nævis', 'Virtual Solo', 'nævis', '2024-09-10',
     'Primeira artista virtual da SM Entertainment, originalmente introduzida como aliada digital do aespa no universo SMCU.'),
    ('H.O.T.', 'Boy Group', 'Moon Hee-jun, Jang Woo-hyuk, Tony An, Kangta, Lee Jae-won', '1996-09-07',
     'Grupo fundador do sistema moderno de idols do K-pop nos anos 90.'),
    ('S.E.S.', 'Girl Group', 'Bada, Eugene, Shoo', '1997-11-28',
     'Primeiro girl group de enorme sucesso da SM Entertainment, pioneiro no R&B pop coreano.'),
    ('TVXQ!', 'Boy Group', 'U-Know Yunho, Max Changmin', '2003-12-26',
     'Uma das maiores potências de turnês de estádio na Ásia e referência absoluta em performance ao vivo.'),
    ('Super Junior', 'Boy Group', 'Leeteuk, Heechul, Yesung, Shindong, Eunhyuk, Donghae, Siwon, Ryeowook, Kyuhyun', '2005-11-06',
     'Pioneiros da Onda Hallyu na América Latina e no mundo com hits como Sorry, Sorry.'),
    ('f(x)', 'Girl Group', 'Victoria, Amber, Luna, Krystal', '2009-09-05',
     'Grupo vanguardista conhecido por electropop experimental, synth-pop e estética artística alternativa.'),
    ('NCT U', 'Subunit', 'Formação rotativa (integrantes do NCT)', '2016-04-09',
     'Unidade rotativa do NCT onde os integrantes variam a cada lançamento conforme o conceito musical.'),
    ('SuperM', 'Supergroup', 'Taemin, Baekhyun, Kai, Taeyong, Ten, Mark', '2019-10-04',
     'Supergrupo formado por destaques do SHINee, EXO, NCT 127 e WayV focado no mercado internacional.'),
    ('GOT the beat', 'Supergroup', 'BoA, Taeyeon, Hyoyeon, Seulgi, Wendy, Karina, Winter', '2022-01-03',
     'Primeira unidade do projeto Girls On Top reunindo artistas femininas de todas as gerações da SM.'),
    ('NCT DOJAEJUNG', 'Subunit', 'Doyoung, Jaehyun, Jungwoo', '2023-04-17',
     'Trio vocal derivado do NCT 127 focado em R&B contemporâneo sofisticado.'),
    ('BoA', 'Solo', 'BoA', '2000-08-25',
     'Conhecida como a Rainha do K-pop, abriu o mercado japonês e consolidou o alcance internacional da SM.'),
    ('Kangta', 'Solo', 'Kangta', '2001-08-19',
     'Vocalista principal do H.O.T. e produtor musical com carreira solo marcada por baladas R&B e pop clássico.'),
    ('Taeyeon', 'Solo', 'Taeyeon', '2015-10-07',
     'Líder e vocalista principal do Girls'' Generation, com carreira solo premiada entre pop-rock, baladas e R&B.')
) AS source (NomeGrupo, TipoGrupo, Membros, DataDebut, Descricao)
ON target.NomeGrupo = source.NomeGrupo
WHEN NOT MATCHED THEN
    INSERT (NomeGrupo, TipoGrupo, Membros, DataDebut, Descricao, AtivoGrupo)
    VALUES (source.NomeGrupo, source.TipoGrupo, source.Membros, source.DataDebut, source.Descricao, 1);
GO

-- =====================================================================
-- 4. COMEBACKS / ERAS (COM CAPAS REAIS DO DOC)
-- =====================================================================

MERGE dbo.Comeback AS target
USING (VALUES
    -- aespa
    ('Savage', 'Savage', '2021-10-05', 'https://www.youtube.com/watch?v=WPdWvnAAurg', 'https://cdn-images.dzcdn.net/images/cover/81fe7fdd37612acbdbb3d4003453c44b/1000x1000-000000-80-0-0.jpg'),
    ('Girls', 'Girls', '2022-07-08', 'https://www.youtube.com/watch?v=dYRITmpFbJ4', 'https://cdn-images.dzcdn.net/images/cover/33ceabbfd8914392bfe229d0b2b6ce37/1000x1000-000000-80-0-0.jpg'),
    ('MY WORLD', 'Spicy', '2023-05-08', 'https://www.youtube.com/watch?v=Os_heh8vPfs', 'https://cdn-images.dzcdn.net/images/cover/34689aa9a53cde87fd188ccca3c813ac/1000x1000-000000-80-0-0.jpg'),
    ('Drama', 'Drama', '2023-11-10', 'https://www.youtube.com/watch?v=D8VEhcPeSlc', 'https://cdn-images.dzcdn.net/images/cover/ff8cfd7342e9ec437e9e19de561a155b/1000x1000-000000-80-0-0.jpg'),
    ('Armageddon', 'Supernova / Armageddon', '2024-05-13', 'https://www.youtube.com/watch?v=phuiiNCxRMg', 'https://cdn-images.dzcdn.net/images/cover/40c12f3b196ddad8dd006f430e586613/1000x1000-000000-80-0-0.jpg'),
    ('Hot Mess', 'Hot Mess', '2024-07-03', 'https://www.youtube.com/watch?v=2h3M3h3k9l0', 'https://cdn-images.dzcdn.net/images/cover/db5b5d038d14b9f60abe76545b1cd199/1000x1000-000000-80-0-0.jpg'),
    ('Whiplash', 'Whiplash', '2024-10-21', 'https://www.youtube.com/watch?v=jWQx2f-CErU', 'https://cdn-images.dzcdn.net/images/cover/bb3517be9700d1e9ae0451e2186eee25/1000x1000-000000-80-0-0.jpg'),
    ('Dirty Work', 'Dirty Work', '2025-06-27', 'https://www.youtube.com/watch?v=aespaDirtyWork', 'https://cdn-images.dzcdn.net/images/cover/69d9755b6ab22d54554a7d7eca8f1c56/1000x1000-000000-80-0-0.jpg'),
    ('Rich Man', 'Rich Man', '2025-09-05', 'https://www.youtube.com/watch?v=aespaRichMan', 'https://cdn-images.dzcdn.net/images/cover/a8b6ad97c94c5acb22add1b58a8d1c83/1000x1000-000000-80-0-0.jpg'),
    ('Lemonade', 'Lemonade', '2026-05-29', 'https://www.youtube.com/watch?v=aespaLemonade', 'https://cdn-images.dzcdn.net/images/cover/b81526e9d17c0c514bfafeb16db7e48c/1000x1000-000000-80-0-0.jpg'),
    ('Kiss n Tell', 'Kiss n Tell', '2026-07-24', 'https://www.youtube.com/watch?v=inxzQt78lOk', 'https://cdn-images.dzcdn.net/images/cover/faa35c36c513d1725a680ebc73db86b5/1000x1000-000000-80-0-0.jpg'),

    -- EXO
    ('MAMA', 'MAMA', '2012-04-09', 'https://www.youtube.com/watch?v=KH6ZwnqZ7Wo', 'https://cdn-images.dzcdn.net/images/cover/839b2c73ddd5542b5b059e5c4ab26d34/1000x1000-000000-80-0-0.jpg'),
    ('XOXO', 'Wolf', '2013-06-03', 'https://www.youtube.com/watch?v=gAal8xHfV0c', 'https://cdn-images.dzcdn.net/images/cover/3a5556a0214313dd16d36d11de9f522f/1000x1000-000000-80-0-0.jpg'),
    ('Growl (Repackage)', 'Growl', '2013-08-05', 'https://www.youtube.com/watch?v=I3dezFzsNss', 'https://cdn-images.dzcdn.net/images/cover/4d9e3d62b391f65476ab4866e912ce34/1000x1000-000000-80-0-0.jpg'),
    ('Miracles in December', 'Miracles in December', '2013-12-09', 'https://www.youtube.com/watch?v=yVLxRXoLaas', 'https://cdn-images.dzcdn.net/images/cover/bdcb835445d8a98f874fe85878b64fb2/1000x1000-000000-80-0-0.jpg'),
    ('Overdose', 'Overdose', '2014-05-07', 'https://www.youtube.com/watch?v=TI0DGvqKZTI', 'https://cdn-images.dzcdn.net/images/cover/0b4cee00c74875369f700cc3a0bd4912/1000x1000-000000-80-0-0.jpg'),
    ('EXODUS', 'Call Me Baby', '2015-03-30', 'https://www.youtube.com/watch?v=yWfsla_Uh80', 'https://cdn-images.dzcdn.net/images/cover/d1df43fe10ddfe773f927385de15ad90/1000x1000-000000-80-0-0.jpg'),
    ('LOVE ME RIGHT (Repackage)', 'Love Me Right', '2015-06-03', 'https://www.youtube.com/watch?v=RuqaVRYDRd0', 'https://cdn-images.dzcdn.net/images/cover/74d58167a602d9a72452fe3760839da2/1000x1000-000000-80-0-0.jpg'),
    ('Sing For You', 'Sing For You', '2015-12-10', 'https://www.youtube.com/watch?v=nQaMrfbFP0U', 'https://cdn-images.dzcdn.net/images/cover/a127eddcd13693bc39c662b646072f69/1000x1000-000000-80-0-0.jpg'),
    ('EX''ACT', 'Monster / Lucky One', '2016-06-09', 'https://www.youtube.com/watch?v=KSH-FVVtTf0', 'https://cdn-images.dzcdn.net/images/cover/f2f7ac469bb8df4801aded36df7117db/1000x1000-000000-80-0-0.jpg'),
    ('LOTTO (Repackage)', 'Lotto', '2016-08-18', 'https://www.youtube.com/watch?v=tbe3EI2Systems', 'https://cdn-images.dzcdn.net/images/cover/60c5bd08f665aea6e9e42a0bf18ef941/1000x1000-000000-80-0-0.jpg'),
    ('For Life', 'For Life', '2016-12-19', 'https://www.youtube.com/watch?v=DTiZ0aCm3rs', 'https://cdn-images.dzcdn.net/images/cover/6333d57b3e1e5059630fb7137f7da1ec/1000x1000-000000-80-0-0.jpg'),
    ('THE WAR', 'Ko Ko Bop', '2017-07-19', 'https://www.youtube.com/watch?v=IdssuxDdqKk', 'https://cdn-images.dzcdn.net/images/cover/0a59bcedebb7d42296de3073a54b9803/1000x1000-000000-80-0-0.jpg'),
    ('The Power of Music (Repackage)', 'Power', '2017-09-05', 'https://www.youtube.com/watch?v=sGRv8ZBLuW0', 'https://cdn-images.dzcdn.net/images/cover/04defea1b3a2650092cde2f5433bf265/1000x1000-000000-80-0-0.jpg'),
    ('Universe', 'Universe', '2017-12-26', 'https://www.youtube.com/watch?v=leu-cTvMWTA', 'https://cdn-images.dzcdn.net/images/cover/d1af497d64dfc7bbcf868ac131826515/1000x1000-000000-80-0-0.jpg'),
    ('DON''T MESS UP MY TEMPO', 'Tempo', '2018-11-02', 'https://www.youtube.com/watch?v=iwd8N6K-sLk', 'https://cdn-images.dzcdn.net/images/cover/fcb1b8113c7889923a5f868db86f12f2/1000x1000-000000-80-0-0.jpg'),
    ('LOVE SHOT (Repackage)', 'Love Shot', '2018-12-13', 'https://www.youtube.com/watch?v=pSudEWBAYRE', 'https://cdn-images.dzcdn.net/images/cover/095f70a9c8de36773497e8b25c79956b/1000x1000-000000-80-0-0.jpg'),
    ('OBSESSION', 'Obsession', '2019-11-27', 'https://www.youtube.com/watch?v=uxmP4b2a0uY', 'https://cdn-images.dzcdn.net/images/cover/25e85e0715043a5e06377172c0d0da37/1000x1000-000000-80-0-0.jpg'),
    ('DON''T FIGHT THE FEELING', 'Don''t Fight the Feeling', '2021-06-07', 'https://www.youtube.com/watch?v=2IkoKhr6Tss', 'https://cdn-images.dzcdn.net/images/cover/50db006ef0f5c17f4e83464b0bddf523/1000x1000-000000-80-0-0.jpg'),
    ('EXIST', 'Cream Soda', '2023-07-10', 'https://www.youtube.com/watch?v=iWd300Q-2b4', 'https://cdn-images.dzcdn.net/images/cover/cbf279057db914c660a6d1b2ec555f87/1000x1000-000000-80-0-0.jpg'),
    ('REVERXE', 'Crown', '2026-01-19', 'https://www.youtube.com/watch?v=exoReverxe2026', 'https://cdn-images.dzcdn.net/images/cover/9d0d18f4dd824700992b9fbe72f7d8bd/1000x1000-000000-80-0-0.jpg'),

    -- NCT 127
    ('NCT #127', 'Fire Truck', '2016-07-10', 'https://www.youtube.com/watch?v=_psXn_5Bi1c', 'https://cdn-images.dzcdn.net/images/cover/c64292f806ab0b4938f5ae0ca9d37743/1000x1000-000000-80-0-0.jpg'),
    ('LIMITLESS', 'Limitless', '2017-01-06', 'https://www.youtube.com/watch?v=zmUn7V6uuZM', 'https://cdn-images.dzcdn.net/images/cover/73e15e8fe78da78c945010ca9e4d7d03/1000x1000-000000-80-0-0.jpg'),
    ('CHERRY BOMB', 'Cherry Bomb', '2017-06-14', 'https://www.youtube.com/watch?v=WkuHLzMMTZM', 'https://cdn-images.dzcdn.net/images/cover/93967daf4d4ea9c1c5d63619bb5cd009/1000x1000-000000-80-0-0.jpg'),
    ('Regular-Irregular', 'Regular', '2018-10-12', 'https://www.youtube.com/watch?v=gj-VU9oK2Yo', 'https://cdn-images.dzcdn.net/images/cover/a65c29a83601a2c490330dd0e98ab528/1000x1000-000000-80-0-0.jpg'),
    ('Regulate (Repackage)', 'Simon Says', '2018-11-23', 'https://www.youtube.com/watch?v=arjy2v7zEI0', 'https://cdn-images.dzcdn.net/images/cover/c1023b418d96fe82bdbc3dfbbd66328e/1000x1000-000000-80-0-0.jpg'),
    ('WE ARE SUPERHUMAN', 'Superhuman', '2019-05-24', 'https://www.youtube.com/watch?v=x95oZnxW5Rc', 'https://cdn-images.dzcdn.net/images/cover/29a43fa1b48f1d3cce141c41d1786988/1000x1000-000000-80-0-0.jpg'),
    ('Neo Zone', 'Kick It', '2020-03-06', 'https://www.youtube.com/watch?v=2OvyA2__Eas', 'https://cdn-images.dzcdn.net/images/cover/3928f3d5dfd2a4ac8b64b2df2b8060a8/1000x1000-000000-80-0-0.jpg'),
    ('Neo Zone: The Final Round', 'Punch', '2020-05-19', 'https://www.youtube.com/watch?v=U08OSl3V4po', 'https://cdn-images.dzcdn.net/images/cover/39026c405460049e805226d38c20e8b2/1000x1000-000000-80-0-0.jpg'),
    ('Sticker', 'Sticker', '2021-09-17', 'https://www.youtube.com/watch?v=1oYWnbTSang', 'https://cdn-images.dzcdn.net/images/cover/54356178659ffca21bf58cbae9a52314/1000x1000-000000-80-0-0.jpg'),
    ('Favorite (Repackage)', 'Favorite (Vampire)', '2021-10-25', 'https://www.youtube.com/watch?v=bS2301_w-vA', 'https://cdn-images.dzcdn.net/images/cover/fe70072b5b86dd90b0cd1fd2e23b271f/1000x1000-000000-80-0-0.jpg'),
    ('2 Baddies', '2 Baddies', '2022-09-16', 'https://www.youtube.com/watch?v=FRilMXijtI0', 'https://cdn-images.dzcdn.net/images/cover/2c2a286481685a377dff9aee844c4c30/1000x1000-000000-80-0-0.jpg'),
    ('Ay-Yo (Repackage)', 'Ay-Yo', '2023-01-30', 'https://www.youtube.com/watch?v=R9At2ICm4LQ', 'https://cdn-images.dzcdn.net/images/cover/9cad13baf511bcd2fb6f62e7e687d1c0/1000x1000-000000-80-0-0.jpg'),
    ('Fact Check', 'Fact Check', '2023-10-06', 'https://www.youtube.com/watch?v=vGuJuW0bDWA', 'https://cdn-images.dzcdn.net/images/cover/8628e13629f7bac70636a78755cca48f/1000x1000-000000-80-0-0.jpg'),
    ('Be There For Me', 'Be There For Me', '2023-12-22', 'https://www.youtube.com/watch?v=5212101_000', 'https://cdn-images.dzcdn.net/images/cover/15b291a5187f09adb67226fd814d4a2c/1000x1000-000000-80-0-0.jpg'),
    ('WALK', 'Walk', '2024-07-15', 'https://www.youtube.com/watch?v=k_2N2a2P_8A', 'https://cdn-images.dzcdn.net/images/cover/285167b264a2b4cee67ba7b2ac03d393/1000x1000-000000-80-0-0.jpg'),

    -- Red Velvet
    ('The Perfect Red Velvet', 'Bad Boy', '2018-01-29', 'https://www.youtube.com/watch?v=J_CFBjAyPWE', 'https://cdn-images.dzcdn.net/images/cover/ccbd6b1ce7a44d4f15af601be6009295/1000x1000-000000-80-0-0.jpg'),
    ('The ReVe Festival: Finale', 'Psycho', '2019-12-23', 'https://www.youtube.com/watch?v=uR8Mrt1IpXg', 'https://cdn-images.dzcdn.net/images/cover/029b5afe1180dfbe53c284154634c50a/1000x1000-000000-80-0-0.jpg'),
    ('Chill Kill', 'Chill Kill', '2023-11-13', 'https://www.youtube.com/watch?v=xlyrt5eAtWb', 'https://cdn-images.dzcdn.net/images/cover/41da53c6509f8c5beb696f2d9369e56b/1000x1000-000000-80-0-0.jpg'),

    -- SHINee
    ('Odd', 'View', '2015-05-18', 'https://www.youtube.com/watch?v=UF53cptEE5k', 'https://cdn-images.dzcdn.net/images/cover/d9111dc7bfdec92346dabe3d9b30c1c7/1000x1000-000000-80-0-0.jpg'),
    ('Don''t Call Me', 'Don''t Call Me', '2021-02-22', 'https://www.youtube.com/watch?v=p6OoY6xNEGw', 'https://cdn-images.dzcdn.net/images/cover/7b161586bdc2b1955719ee6daa70e838/1000x1000-000000-80-0-0.jpg'),
    ('HARD', 'HARD', '2023-06-26', 'https://www.youtube.com/watch?v=lrDe3_0p26k', 'https://cdn-images.dzcdn.net/images/cover/503ebd49d17a5ceb6113c19679c8646c/1000x1000-000000-80-0-0.jpg'),

    -- Girls' Generation
    ('The Boys', 'The Boys', '2011-10-19', 'https://www.youtube.com/watch?v=6pA_Tou-dpi', 'https://cdn-images.dzcdn.net/images/cover/3d30dea7b81e8f1fcfc296ca678c0d6c/1000x1000-000000-80-0-0.jpg'),
    ('Lion Heart', 'Lion Heart', '2015-08-18', 'https://www.youtube.com/watch?v=nVCubhQ454c', 'https://cdn-images.dzcdn.net/images/cover/af8b453bc2a15a9b337a9916ecdea348/1000x1000-000000-80-0-0.jpg'),
    ('FOREVER 1', 'FOREVER 1', '2022-08-05', 'https://www.youtube.com/watch?v=Qpf26PtBXgo', 'https://cdn-images.dzcdn.net/images/cover/04b58518030ca118ad3b6a15e0a60577/1000x1000-000000-80-0-0.jpg'),

    -- NCT DREAM
    ('Hot Sauce', 'Hot Sauce', '2021-05-10', 'https://www.youtube.com/watch?v=PkKnp4SdE-w', 'https://cdn-images.dzcdn.net/images/cover/d0d4b07273e6ce902e5a9d5a7a0f4d66/1000x1000-000000-80-0-0.jpg'),
    ('ISTJ', 'ISTJ', '2023-07-17', 'https://www.youtube.com/watch?v=XDnGdcgd3Ps', 'https://cdn-images.dzcdn.net/images/cover/ea537d2637fefface4e7836e9916a59d/1000x1000-000000-80-0-0.jpg'),
    ('DREAM( )SCAPE', 'Smoothie', '2024-03-25', 'https://www.youtube.com/watch?v=qQOj-oDNcxw', 'https://cdn-images.dzcdn.net/images/cover/87b3129c18746ffe332e5e532980ff25/1000x1000-000000-80-0-0.jpg')
) AS source (Titulo, TitleTrack, DataLancamento, MusicVideo, Capa)
ON target.Titulo = source.Titulo
WHEN MATCHED THEN
    UPDATE SET
        target.MusicVideo = source.MusicVideo,
        target.Capa = source.Capa
WHEN NOT MATCHED THEN
    INSERT (Titulo, TitleTrack, DataLancamento, MusicVideo, Capa)
    VALUES (source.Titulo, source.TitleTrack, source.DataLancamento, source.MusicVideo, source.Capa);
GO

-- =====================================================================
-- 5. ALBUNS FISICOS (COM FOTOS REAIS DO AESPA E DEMAIS GRUPOS)
-- =====================================================================

MERGE dbo.AlbumFisico AS target
USING (
    SELECT c.IdComeback, g.IdGrupo, v.Versao, v.FotoProduto
    FROM (VALUES
        -- aespa (com URLs reais do documento)
        ('Savage', 'aespa', 'P.O.S Version (Case)', 'https://pbs.twimg.com/media/E_aLEJ6UUAEftiP.jpg'),
        ('Savage', 'aespa', 'Hallucination Quest Version', 'https://m.media-amazon.com/images/I/81a787I9F-L._UF1000,1000_QL80_.jpg'),
        ('Savage', 'aespa', 'Synk Dive Version', 'https://bakbak.eu/wp-content/uploads/2022/06/AESALBSVS-PK1.webp'),
        ('Girls', 'aespa', 'Real World Version', 'https://eurostore.warnermusic.com/cdn/shop/files/girls_real_word.jpg?v=1736524401&width=1024'),
        ('Girls', 'aespa', 'Kwangya Version', 'https://imusic.b-cdn.net/images/item/original/920/8809755508920.jpg?aespa-2022-girls-cd-merch&class=scaled&v=1658389497'),
        ('Girls', 'aespa', 'Digipack Version (Karina)', 'https://afosto-cdn-01.afosto.com/atefn/product/5379486780-image.png'),
        ('Girls', 'aespa', 'Digipack Version (Giselle)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQ4k34zNHDocgahd-PqjXE2Oxfv4oKJzBuXOyDMslND4Q&s=10'),
        ('Girls', 'aespa', 'Digipack Version (Winter)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSXXZbuiy9U-SDdkqYzdQxNj72iPPJgm_NOUL9ruORQ9w&s'),
        ('Girls', 'aespa', 'Digipack Version (Ningning)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQvVJsGnL5h9rKpGTdAlUBzWIynmQNfWjrQz1FmLBioDnHIr0mZASzaIa2_&s=10'),
        ('MY WORLD', 'aespa', 'Intro Version', 'https://m.media-amazon.com/images/I/718wlESB1cL._UF1000,1000_QL80_.jpg'),
        ('MY WORLD', 'aespa', 'Tabloid Version', 'https://m.media-amazon.com/images/I/81HVshtyRdL._UF1000,1000_QL80_.jpg'),
        ('MY WORLD', 'aespa', 'Zine Version (Spicy)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTbTpSfRUrv6kzVEYarIpWKQgvonYI5TyP-evR5nCYKA-U1AmI_sd0eU-0&s=10'),
        ('MY WORLD', 'aespa', 'Zine Version (Welcome To MY World)', 'https://kpopusaonline.com/cdn/shop/files/aespa-zine-welcome-to-my-world.png?v=1739230188&width=1780'),
        ('MY WORLD', 'aespa', 'Poster Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRYRzD_lEtlTnpj17RcW7I5X_Pvl0OQ9BNISlEE4JnWCg&s=10'),
        ('MY WORLD', 'aespa', 'SMini Version', 'https://down-br.img.susercontent.com/file/sg-11134207-7rbld-lmx3shjz6oujee'),
        ('Drama', 'aespa', 'Giant Version', 'https://m.media-amazon.com/images/I/61RWmUeFv2L._UF1000,1000_QL80_.jpg'),
        ('Drama', 'aespa', 'Scene Version', 'https://m.media-amazon.com/images/I/81Xus16iP9L._UF1000,1000_QL80_.jpg'),
        ('Drama', 'aespa', 'Sequence Version', 'https://m.media-amazon.com/images/I/81sVyS5ZBlL._UF1000,1000_QL80_.jpg'),
        ('Drama', 'aespa', 'Drama Version (Photobook)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSjbeTXYU2I3Mm44CdWikMByCOAW8TR9ja4sfl7TZcnkw&s=10'),
        ('Drama', 'aespa', 'SMini Version', 'https://down-br.img.susercontent.com/file/sg-11134207-7rbnf-lnmawarb8o8672'),
        ('Armageddon', 'aespa', 'CD Player Version', 'https://i.ebayimg.com/images/g/4Y0AAOSw4HhmsFO-/s-l1200.jpg'),
        ('Armageddon', 'aespa', 'Superbeing Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTAu81c7wrr1iC90452CxRrlJ-XfP0a5rI2BnL0x5r5tIb1KWX18gLdMg7h&s=10'),
        ('Armageddon', 'aespa', 'My Power Version', 'https://m.media-amazon.com/images/I/71SZOIkZ3GL.jpg'),
        ('Armageddon', 'aespa', 'Zine Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTE1afqAv3uxy6LhXYkj5v8qtft4e7ha0CLfkq0lzsKCg&s=10'),
        ('Armageddon', 'aespa', 'Poster Version', 'https://down-br.img.susercontent.com/file/sg-11134207-7rd44-lvo9uop13bim50'),
        ('Armageddon', 'aespa', 'Authentic Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQYpuBYSJlsiKNYBgF6weJaXAZH8suVBGy7b0kn7cfFWVlj-HRssGPHUjBq&s=10'),
        ('Armageddon', 'aespa', 'SMini Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQM4oABSJzmC-ZyZrUul9fMrWzIC6kC-yo2q0KoOw8azg&s=10'),
        ('Hot Mess', 'aespa', 'Limited Edition (Hot Mess Ver.)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcT03O38--DuhTqDtCe5owcszV0XypPLY-qrDkHNc_nxKXAoYpS7LKbpbwoR&s=10'),
        ('Hot Mess', 'aespa', 'Limited Edition (Poster Ver.)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRGd0s48HuJ0WQ5zvwiD-ErCo-97RzAPoFn6i0g8jQvtg&s=10'),
        ('Hot Mess', 'aespa', 'Regular Edition (Warner Music)', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTBNkhzsmc_G_H9F6h4rsyX8zPAqLyRkPdDUzLOIoIuLhBsw4j6DNdWu1gi&s=10'),
        ('Whiplash', 'aespa', 'Beat Version', 'https://m.media-amazon.com/images/I/81XzR75dPzL._UF350,350_QL50_.jpg'),
        ('Whiplash', 'aespa', 'Speed Version', 'https://cdn.shopify.com/s/files/1/0589/0844/2805/files/All__O_a2536f6e-20b0-49a6-9f88-68270d7ecdc1.jpg?v=1728634857'),
        ('Whiplash', 'aespa', 'Limited Edition (T-Shirt Ver.)', 'https://coverartarchive.org/release/296c8a31-2790-46fc-bf8c-8ca60a038cdd/45297624313-500.jpg'),
        ('Whiplash', 'aespa', 'SMini Version', 'https://m.media-amazon.com/images/I/71u1gkhPjcL._UF1000,1000_QL80_.jpg'),
        ('Whiplash', 'aespa', 'LP Vinyl Version', 'https://acdn-us.mitiendanube.com/stores/987/955/products/s-l1600-2024-12-11t143823-325-7450e2dd2c7ba7faf617339387554980-1024-1024.webp'),
        ('Dirty Work', 'aespa', 'Dirty Worker Version', 'https://m.media-amazon.com/images/I/81fllwVU-eL._UF350,350_QL80_.jpg'),
        ('Dirty Work', 'aespa', 'Dirty Case Version', 'https://m.media-amazon.com/images/I/7151OUzshcL._UF1000,1000_QL80_.jpg'),
        ('Dirty Work', 'aespa', 'Dirty Code Version', 'https://cdn.shopify.com/s/files/1/2662/2642/files/aespa_-_Dirty_Work_SINGLE_ALBUM_Dirty_Code_Version_Infographic.webp?v=1751553713'),
        ('Dirty Work', 'aespa', 'Limited Ring Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQHXxc300V0q4BDLcRnxyAlpZ1haPltQT5AbqbGMrxueN2tYyObBbERG6rB&s=10'),
        ('Rich Man', 'aespa', 'Energy Version', 'https://coverartarchive.org/release/ea6c0240-4468-49f8-bafe-49e149fac885/43064347359-500.jpg'),
        ('Rich Man', 'aespa', 'Rich Man Bag Version', 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTUemJ3FOBtTrPpIQGTAcPeesErFB6VP_HGlJpZ1u6H1bJNC_zYsmhAqFHi&s=10'),
        ('Rich Man', 'aespa', 'Burst Version', 'https://imusic.b-cdn.net/images/item/original/024/8800331290024.jpg?aespa-2025-6th-mini-album-rich-man-burst-ver-cd&class=scaled&v=1756547543'),
        ('Rich Man', 'aespa', 'Guitar Pick Version', 'https://officialnamane.com/cdn/shop/files/richman_guitar_pick.jpg?v=1786377936'),
        ('Rich Man', 'aespa', 'SMini Version', NULL),
        ('Lemonade', 'aespa', 'Zest Version', 'https://i.scdn.co/image/ab67616d0000b27353ca3f7b64b26001a22ea1c3'),
        ('Lemonade', 'aespa', 'Sparkling Version', NULL),
        ('Lemonade', 'aespa', 'Glass Bottle Limited Version', 'https://down-br.img.susercontent.com/file/sg-11134207-822wj-moge5p8klslr2b'),
        ('Lemonade', 'aespa', 'SMini Version', 'https://imusic.b-cdn.net/images/item/original/000/8804775478000.jpg?aespa-2026-lemonade-digital-code-merch&class=scaled&v=1780405003'),
        ('Kiss n Tell', 'aespa', 'First Press Limited A', 'https://coverartarchive.org/release/65b4de8e-3371-4fdb-8f52-7a9b8b9b41ce/45729851002-500.jpg'),
        ('Kiss n Tell', 'aespa', 'First Press Limited B', NULL),
        ('Kiss n Tell', 'aespa', 'Regular Edition', 'https://coverartarchive.org/release/e75b9893-1e28-4d3f-8c6a-92be6df091dd/45729872014-500.jpg'),

        -- EXO (usa capa do comeback como foto fallback se nao houver capa fisica especifica)
        ('MAMA', 'EXO', 'EXO-K Korean Version', NULL),
        ('MAMA', 'EXO', 'EXO-M Chinese Version', NULL),
        ('XOXO', 'EXO', 'Kiss Version (Korean)', NULL),
        ('XOXO', 'EXO', 'Hug Version (Chinese)', NULL),
        ('Growl (Repackage)', 'EXO', 'Kiss Version (Korean)', NULL),
        ('Growl (Repackage)', 'EXO', 'Hug Version (Chinese)', NULL),
        ('OBSESSION', 'EXO', 'EXO Version', NULL),
        ('EXIST', 'EXO', 'Photo Book Version (A/B/C)', NULL),
        ('REVERXE', 'EXO', 'Photobook Version', NULL),

        -- NCT 127
        ('CHERRY BOMB', 'NCT 127', 'Standard CD Photobook', NULL),
        ('Neo Zone', 'NCT 127', 'N Version', NULL),
        ('Sticker', 'NCT 127', 'Sticker Version', NULL),
        ('2 Baddies', 'NCT 127', '2 Baddies Version', NULL),
        ('Fact Check', 'NCT 127', 'Chandelier Version', NULL),
        ('WALK', 'NCT 127', 'Walk Version', NULL),

        -- Red Velvet
        ('The Perfect Red Velvet', 'Red Velvet', 'Standard Photobook Version', NULL),
        ('The ReVe Festival: Finale', 'Red Velvet', 'Finale Version', NULL),
        ('Chill Kill', 'Red Velvet', 'Bag Version', NULL),

        -- SHINee
        ('Odd', 'SHINee', 'Version A', NULL),
        ('Don''t Call Me', 'SHINee', 'Reality Version', NULL),
        ('HARD', 'SHINee', 'Package Version', NULL),

        -- Girls' Generation
        ('The Boys', 'Girls'' Generation', 'Tin Case Version', NULL),
        ('Lion Heart', 'Girls'' Generation', 'Standard CD Version', NULL),
        ('FOREVER 1', 'Girls'' Generation', 'Deluxe Version', NULL),

        -- NCT DREAM
        ('Hot Sauce', 'NCT DREAM', 'Crazy Version', NULL),
        ('ISTJ', 'NCT DREAM', 'Photobook Version', NULL),
        ('DREAM( )SCAPE', 'NCT DREAM', 'Smoothie Version', NULL)
    ) AS v(TituloComeback, NomeGrupo, Versao, FotoProduto)
    JOIN dbo.Comeback c ON c.Titulo = v.TituloComeback
    JOIN dbo.Grupo g ON g.NomeGrupo = v.NomeGrupo
) AS source
ON target.IdComeback = source.IdComeback
   AND target.IdGrupo = source.IdGrupo
   AND target.Versao = source.Versao
WHEN MATCHED AND source.FotoProduto IS NOT NULL THEN
    UPDATE SET target.FotoProduto = source.FotoProduto
WHEN NOT MATCHED THEN
    INSERT (IdComeback, IdGrupo, Versao, FotoProduto)
    VALUES (source.IdComeback, source.IdGrupo, source.Versao, source.FotoProduto);
GO

-- =====================================================================
-- 6. LIGHTSTICKS OFICIAIS (IdComeback = NULL)
-- =====================================================================

MERGE dbo.AlbumFisico AS target
USING (
    SELECT g.IdGrupo, v.Versao, v.FotoProduto
    FROM (VALUES
        ('aespa',              'Official Fanlight Ver. 2',               'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRFRCG89QQmp8-IfEDGXny_R1WhL-OQJFv6Ji9TIsBsxg&s=10'),
        ('EXO',                'Official Fanlight Ver. 3',               NULL),
        ('NCT 127',            'Official Fanlight Ver. 2 (Meumwonbong)', NULL),
        ('NCT DREAM',          'Official Fanlight Ver. 2 (Meumwonbong)', NULL),
        ('WayV',               'Official Fanlight Ver. 2 (Leekbong)',    NULL),
        ('Red Velvet',         'Official Fanlight (KimManBong)',         NULL),
        ('SHINee',             'Official Fanlight (Shating Star)',       NULL),
        ('Girls'' Generation', 'Official Fanlight (S♡NE Bong)',          NULL),
        ('RIIZE',              'Official Fanlight',                      NULL),
        ('Super Junior',       'Official Fanlight Ver. 2 (Super Bong)',  NULL),
        ('TVXQ!',              'Official Fanlight (Starlight)',          NULL)
    ) AS v(NomeGrupo, Versao, FotoProduto)
    JOIN dbo.Grupo g ON g.NomeGrupo = v.NomeGrupo
) AS source
ON target.IdComeback IS NULL
   AND target.IdGrupo = source.IdGrupo
   AND target.Versao = source.Versao
WHEN MATCHED AND source.FotoProduto IS NOT NULL THEN
    UPDATE SET target.FotoProduto = source.FotoProduto
WHEN NOT MATCHED THEN
    INSERT (IdComeback, IdGrupo, Versao, FotoProduto)
    VALUES (NULL, source.IdGrupo, source.Versao, source.FotoProduto);
GO

-- =====================================================================
-- 7. CONFERENCIA FINAL
-- =====================================================================

SELECT
    (SELECT COUNT(*) FROM dbo.Usuario WHERE Ativo = 1)                   AS TotalUsuarios,
    (SELECT COUNT(*) FROM dbo.Grupo WHERE AtivoGrupo = 1)                AS TotalArtistas,
    (SELECT COUNT(*) FROM dbo.Comeback)                                  AS TotalComebacks,
    (SELECT COUNT(*) FROM dbo.AlbumFisico WHERE IdComeback IS NOT NULL)  AS TotalAlbunsFisicos,
    (SELECT COUNT(*) FROM dbo.AlbumFisico WHERE IdComeback IS NULL)      AS TotalLightsticks;
GO
