
CREATE TABLE dbo.ZahtevZaIzdavanjeKartica_JSON
(
    zahtevKarticeID INT NOT NULL PRIMARY KEY,
    dokument NVARCHAR(MAX) NOT NULL,
    datumArhiviranja DATETIME2 NOT NULL
        DEFAULT SYSUTCDATETIME(),

    CONSTRAINT FK_JSON_ZahtevKartica
        FOREIGN KEY (zahtevKarticeID)
        REFERENCES dbo.ZahtevZaIzdavanjeKartica(zahtevKarticeID),

    CONSTRAINT CK_ZahtevKartica_JSON
        CHECK (ISJSON(dokument) = 1)
);
