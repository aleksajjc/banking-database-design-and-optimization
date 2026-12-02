USE BankaRacuniDB;
GO

SET XACT_ABORT ON;

IF COL_LENGTH('dbo.Klijent', 'ulicaBroj') IS NULL
BEGIN
    THROW 51030,
        'Tabela Klijent je vec particionisana ili nema ocekivanu strukturu.',
        1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    EXEC(N'
        DROP TABLE IF EXISTS dbo.Klijent_Kontakt;
        DROP TABLE IF EXISTS dbo.Klijent_Poslovni;
    ');

    EXEC(N'
        CREATE TABLE dbo.Klijent_Kontakt
        (
            klijentID INT NOT NULL PRIMARY KEY,
            ulicaBroj NVARCHAR(200),
            poslovniTelefon VARCHAR(30),
            poslovniEmail NVARCHAR(254),
            webStranica NVARCHAR(255),
            postanskiBrSedista VARCHAR(12),
            mestoID INT NOT NULL,

            CONSTRAINT FK_KlijentKontakt_Klijent
                FOREIGN KEY (klijentID)
                REFERENCES dbo.Klijent(klijentID),

            CONSTRAINT FK_KlijentKontakt_Mesto
                FOREIGN KEY (mestoID)
                REFERENCES dbo.Mesto(mestoID)
        );
    ');

    EXEC(N'
        INSERT INTO dbo.Klijent_Kontakt
        (
            klijentID,
            ulicaBroj,
            poslovniTelefon,
            poslovniEmail,
            webStranica,
            postanskiBrSedista,
            mestoID
        )
        SELECT
            klijentID,
            ulicaBroj,
            poslovniTelefon,
            poslovniEmail,
            webStranica,
            postanskiBrSedista,
            mestoID
        FROM dbo.Klijent;
    ');

    ALTER TABLE dbo.Klijent
    DROP CONSTRAINT FK_Klijent_Mesto;

    ALTER TABLE dbo.Klijent
    DROP COLUMN
        ulicaBroj,
        poslovniTelefon,
        poslovniEmail,
        webStranica,
        postanskiBrSedista,
        mestoID;

    EXEC(N'
        CREATE OR ALTER VIEW dbo.vw_Klijent
        AS
        SELECT
            p.klijentID,
            p.PIB,
            p.maticniBroj,
            p.poslovnoIme,
            k.ulicaBroj,
            k.poslovniTelefon,
            k.poslovniEmail,
            p.delatnost,
            k.webStranica,
            p.drzavaOsnivanja,
            p.brojZaposlenih,
            p.sifraDelatnosti,
            k.postanskiBrSedista,
            p.tipKlijentaID,
            k.mestoID,
            p.nazivTipa,
            p.aktuelniOcekivaniUkupniMesecniPromet
        FROM dbo.Klijent p
        JOIN dbo.Klijent_Kontakt k
            ON p.klijentID = k.klijentID;
    ');

    -- 6. INSTEAD OF INSERT triger
    EXEC(N'
        CREATE OR ALTER TRIGGER trg_vw_KlijentInsert
        ON dbo.vw_Klijent
        INSTEAD OF INSERT
        AS
        BEGIN
            SET NOCOUNT ON;

            DECLARE @NoviKlijenti TABLE
            (
                klijentID INT,
                PIB VARCHAR(9)
            );

            INSERT INTO dbo.Klijent
            (
                PIB,
                maticniBroj,
                poslovnoIme,
                delatnost,
                drzavaOsnivanja,
                brojZaposlenih,
                sifraDelatnosti,
                tipKlijentaID
            )
            OUTPUT inserted.klijentID, inserted.PIB
            INTO @NoviKlijenti
            SELECT
                i.PIB,
                i.maticniBroj,
                i.poslovnoIme,
                i.delatnost,
                i.drzavaOsnivanja,
                i.brojZaposlenih,
                i.sifraDelatnosti,
                i.tipKlijentaID
            FROM inserted i;

            INSERT INTO dbo.Klijent_Kontakt
            (
                klijentID,
                ulicaBroj,
                poslovniTelefon,
                poslovniEmail,
                webStranica,
                postanskiBrSedista,
                mestoID
            )
            SELECT
                n.klijentID,
                i.ulicaBroj,
                i.poslovniTelefon,
                i.poslovniEmail,
                i.webStranica,
                i.postanskiBrSedista,
                i.mestoID
            FROM inserted i
            JOIN @NoviKlijenti n
                ON i.PIB = n.PIB;
        END;
    ');

    -- 7. INSTEAD OF UPDATE triger
    EXEC(N'
        CREATE OR ALTER TRIGGER trg_vw_KlijentUpdate
        ON dbo.vw_Klijent
        INSTEAD OF UPDATE
        AS
        BEGIN
            SET NOCOUNT ON;

            IF NOT EXISTS (SELECT 1 FROM inserted)
                RETURN;

            -- Zabrana izmene zasticenih atributa
            IF UPDATE(klijentID)
               OR UPDATE(tipKlijentaID)
               OR UPDATE(nazivTipa)
               OR UPDATE(aktuelniOcekivaniUkupniMesecniPromet)
            BEGIN
                THROW 51020,
                    ''Direktna izmena zasticenih atributa nije dozvoljena.'',
                    1;
            END;

            -- Azuriranje poslovnog imena
            IF UPDATE(poslovnoIme)
            BEGIN
                UPDATE p
                SET p.poslovnoIme = i.poslovnoIme
                FROM dbo.Klijent p
                JOIN inserted i
                    ON p.klijentID = i.klijentID;
            END;

            -- Azuriranje ostalih poslovnih podataka
            IF UPDATE(PIB)
               OR UPDATE(maticniBroj)
               OR UPDATE(delatnost)
               OR UPDATE(drzavaOsnivanja)
               OR UPDATE(brojZaposlenih)
               OR UPDATE(sifraDelatnosti)
            BEGIN
                UPDATE p
                SET
                    p.PIB = i.PIB,
                    p.maticniBroj = i.maticniBroj,
                    p.delatnost = i.delatnost,
                    p.drzavaOsnivanja = i.drzavaOsnivanja,
                    p.brojZaposlenih = i.brojZaposlenih,
                    p.sifraDelatnosti = i.sifraDelatnosti
                FROM dbo.Klijent p
                JOIN inserted i
                    ON p.klijentID = i.klijentID;
            END;

            -- Azuriranje kontakt podataka
            IF UPDATE(ulicaBroj)
               OR UPDATE(poslovniTelefon)
               OR UPDATE(poslovniEmail)
               OR UPDATE(webStranica)
               OR UPDATE(postanskiBrSedista)
               OR UPDATE(mestoID)
            BEGIN
                UPDATE k
                SET
                    k.ulicaBroj = i.ulicaBroj,
                    k.poslovniTelefon = i.poslovniTelefon,
                    k.poslovniEmail = i.poslovniEmail,
                    k.webStranica = i.webStranica,
                    k.postanskiBrSedista = i.postanskiBrSedista,
                    k.mestoID = i.mestoID
                FROM dbo.Klijent_Kontakt k
                JOIN inserted i
                    ON k.klijentID = i.klijentID;
            END;
        END;
    ');

    -- 8. INSTEAD OF DELETE triger
    EXEC(N'
        CREATE OR ALTER TRIGGER trg_vw_KlijentDelete
        ON dbo.vw_Klijent
        INSTEAD OF DELETE
        AS
        BEGIN
            SET NOCOUNT ON;

            DELETE k
            FROM dbo.Klijent_Kontakt k
            JOIN deleted d
                ON k.klijentID = d.klijentID;

            DELETE p
            FROM dbo.Klijent p
            JOIN deleted d
                ON p.klijentID = d.klijentID;
        END;
    ');

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Prikaz prve particije
SELECT * FROM dbo.Klijent;

-- Prikaz druge particije
SELECT * FROM dbo.Klijent_Kontakt;

-- Prikaz kompletnih podataka preko pogleda
SELECT * FROM dbo.vw_Klijent;
GO