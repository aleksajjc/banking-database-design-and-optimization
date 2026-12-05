INSERT INTO dbo.ZahtevZaIzdavanjeKartica_JSON
(
    zahtevKarticeID,
    dokument
)
SELECT
    z.zahtevKarticeID,

    (
        SELECT
            z.zahtevKarticeID,
            z.nazivNosiocaNaKartici,
            z.datumPotpisivanja,
            z.nacinKomunikacije,
            z.racunID,
            z.kontaktLiceID,
            z.zastupnikID,

            z.nacinDostaveKartice AS [dostava.nacin],
            z.ekspozituraZaDostavu AS [dostava.ekspozitura],

            JSON_QUERY
            (
                (
                    SELECT
                        k.fizickoLiceID,
                        f.ime,
                        f.prezime,

                        JSON_QUERY
                        (
                            (
                                SELECT
                                    t.vrstaKarticeID,
                                    v.nazivVrsteKartice AS vrsta,
                                    t.mesecniLimit
                                FROM dbo.TrazenaKartica t
                                JOIN dbo.VrstaKartice v
                                    ON t.vrstaKarticeID = v.vrstaKarticeID
                                WHERE t.zahtevKarticeID = k.zahtevKarticeID
                                  AND t.fizickoLiceID = k.fizickoLiceID
                                FOR JSON PATH, INCLUDE_NULL_VALUES
                            )
                        ) AS kartice

                    FROM dbo.KorisnikUZahtevu k
                    JOIN dbo.FizickoLice f
                        ON k.fizickoLiceID = f.fizickoLiceID
                    WHERE k.zahtevKarticeID = z.zahtevKarticeID
                    FOR JSON PATH
                )
            ) AS korisnici

        FOR JSON PATH,
            INCLUDE_NULL_VALUES,
            WITHOUT_ARRAY_WRAPPER
    )

FROM dbo.ZahtevZaIzdavanjeKartica z
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.ZahtevZaIzdavanjeKartica_JSON d
    WHERE d.zahtevKarticeID = z.zahtevKarticeID
);

-- Prikaz sacuvanih JSON dokumenata
SELECT *
FROM dbo.ZahtevZaIzdavanjeKartica_JSON;