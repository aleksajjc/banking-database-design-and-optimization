CREATE PARTITION FUNCTION pf_TrazenaKarticaLimit (DECIMAL(18,2))
AS RANGE LEFT FOR VALUES(50000.00, 100000.00);
GO

ALTER DATABASE BankaRacuniDB ADD FILEGROUP FG_LimitNiski;
ALTER DATABASE BankaRacuniDB ADD FILEGROUP FG_LimitSrednji;
ALTER DATABASE BankaRacuniDB ADD FILEGROUP FG_LimitVisoki;

ALTER DATABASE BankaRacuniDB ADD FILE(
	NAME = 'Banka_LimitNiski',
	FILENAME = 'C:\Banka_LimitNiski.ndf'
) TO FILEGROUP FG_LimitNiski
GO

ALTER DATABASE BankaRacuniDB ADD FILE(
	NAME = 'Banka_LimitSrednji',
	FILENAME = 'C:\Banka_LimitSrednji.ndf'
) TO FILEGROUP FG_LimitSrednji
GO

ALTER DATABASE BankaRacuniDB ADD FILE(
	NAME = 'Banka_LimitVisoki',
	FILENAME = 'C:\Banka_LimitVisoki.ndf'
) TO FILEGROUP FG_LimitVisoki
GO

CREATE PARTITION SCHEME p_TrazenaKarticaLimit
AS PARTITION pf_TrazenaKarticaLimit
TO(
	FG_LimitNiski,
	FG_LimitSrednji,
	FG_LimitVisoki
);
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    ALTER TABLE dbo.TrazenaKartica
    DROP CONSTRAINT PK_TrazenaKartica;

    CREATE CLUSTERED INDEX IX_TrazenaKartica_Limit
    ON dbo.TrazenaKartica (mesecniLimit)
    ON p_TrazenaKarticaLimit (mesecniLimit);

    ALTER TABLE dbo.TrazenaKartica
    ADD CONSTRAINT PK_TrazenaKartica
    PRIMARY KEY NONCLUSTERED
    (
        zahtevKarticeID,
        fizickoLiceID,
        vrstaKarticeID
    ) ON [PRIMARY];

    DROP TABLE IF EXISTS dbo.TrazenaKartica_Partitioned;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Prikaz redova po particijama
SELECT
    zahtevKarticeID,
    mesecniLimit,
    $PARTITION.pf_TrazenaKarticaLimit(mesecniLimit)
        AS particija
FROM dbo.TrazenaKartica;