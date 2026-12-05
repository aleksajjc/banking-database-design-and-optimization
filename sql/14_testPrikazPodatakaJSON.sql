-- Prikaz odredjene vrednosti iz JSON-a
SELECT
	zahtevKarticeID,
	JSON_VALUE(dokument,'$.nazivNosiocaNaKartici') AS nazivNosioca,
	JSON_VALUE(dokument,'$.dostava.nacin') AS nacinDostave
FROM ZahtevZaIzdavanjeKartica_JSON
;


-- Prikaz niz-a iz JSON-a
SELECT
    zahtevKarticeID,
    JSON_QUERY(dokument, '$.korisnici') AS korisnici
FROM dbo.ZahtevZaIzdavanjeKartica_JSON;


-- Prikaz kako izgleda tabelarni prikaz nakon dovlaèenja iz JSON-a
SELECT
    d.zahtevKarticeID,
    k.fizickoLiceID,
    k.ime,
    k.prezime
FROM dbo.ZahtevZaIzdavanjeKartica_JSON d

CROSS APPLY OPENJSON(d.dokument, '$.korisnici')
WITH
(
    fizickoLiceID INT '$.fizickoLiceID',
    ime NVARCHAR(100) '$.ime',
    prezime NVARCHAR(100) '$.prezime'
) k;


-- Prikaz hibridnog upita
SELECT
    kl.poslovnoIme,
    r.brojRacuna,
    d.zahtevKarticeID,
    korisnik.ime,
    korisnik.prezime,
    kartica.vrsta,
    kartica.mesecniLimit

FROM dbo.ZahtevZaIzdavanjeKartica_JSON d

JOIN dbo.ZahtevZaIzdavanjeKartica z
    ON d.zahtevKarticeID = z.zahtevKarticeID

JOIN dbo.Racun r
    ON z.racunID = r.racunID

JOIN dbo.Klijent kl
    ON r.klijentID = kl.klijentID

CROSS APPLY OPENJSON(d.dokument, '$.korisnici')
WITH
(
    ime NVARCHAR(100) '$.ime',
    prezime NVARCHAR(100) '$.prezime',
    kartice NVARCHAR(MAX) '$.kartice' AS JSON
) korisnik

CROSS APPLY OPENJSON(korisnik.kartice)
WITH
(
    vrsta NVARCHAR(100) '$.vrsta',
    mesecniLimit DECIMAL(18,2) '$.mesecniLimit'
) kartica

WHERE kartica.mesecniLimit > 100000;