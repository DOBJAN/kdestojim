-- Testovací parcely pro lokální vývoj
-- Reálné přibližné polohy parcel v Praze (geometrie zjednodušena pro seed data)
-- NEPOUŽÍVAT v produkci – nahradit importem z INSPIRE WFS

INSERT INTO parcely (parcela_id, cislo_parcely, katastr_kod, katastr_nazev, druh_pozemku, druh_kod, vymera_m2, ma_omezeni, geom)
VALUES
  -- Václavské náměstí (zastavěná plocha)
  ('727482:1234', '1234', 727482, 'Nové Město', 'zastavěná plocha a nádvoří', 13, 850, false,
   ST_Multi(ST_GeomFromText('POLYGON((14.4272 50.0815, 14.4278 50.0815, 14.4278 50.0819, 14.4272 50.0819, 14.4272 50.0815))', 4326))),

  -- Stromovka (ostatní plocha – park)
  ('727598:567/2', '567/2', 727598, 'Holešovice', 'ostatní plocha', 14, 125000, false,
   ST_Multi(ST_GeomFromText('POLYGON((14.4118 50.1018, 14.4155 50.1018, 14.4155 50.1038, 14.4118 50.1038, 14.4118 50.1018))', 4326))),

  -- Vinohrady (zahrada)
  ('729370:89/3', '89/3', 729370, 'Vinohrady', 'zahrada', 5, 420, true,
   ST_Multi(ST_GeomFromText('POLYGON((14.4418 50.0755, 14.4425 50.0755, 14.4425 50.0760, 14.4418 50.0760, 14.4418 50.0755))', 4326))),

  -- Letňany (orná půda)
  ('730123:2001/4', '2001/4', 730123, 'Letňany', 'orná půda', 2, 12500, false,
   ST_Multi(ST_GeomFromText('POLYGON((14.5218 50.1255, 14.5235 50.1255, 14.5235 50.1268, 14.5218 50.1268, 14.5218 50.1255))', 4326))),

  -- Kunratický les (lesní pozemek)
  ('728375:501', '501', 728375, 'Kunratice', 'lesní pozemek', 10, 85000, false,
   ST_Multi(ST_GeomFromText('POLYGON((14.4718 50.0155, 14.4755 50.0155, 14.4755 50.0188, 14.4718 50.0188, 14.4718 50.0155))', 4326))),

  -- Braník (trvalý travní porost)
  ('728314:1100/6', '1100/6', 728314, 'Braník', 'trvalý travní porost', 7, 3200, false,
   ST_Multi(ST_GeomFromText('POLYGON((14.4118 49.9955, 14.4128 49.9955, 14.4128 49.9963, 14.4118 49.9963, 14.4118 49.9955))', 4326))),

  -- Císařský ostrov (vodní plocha)
  ('727457:777', '777', 727457, 'Holešovice', 'vodní plocha', 11, 18500, false,
   ST_Multi(ST_GeomFromText('POLYGON((14.4218 50.1115, 14.4258 50.1115, 14.4258 50.1138, 14.4218 50.1138, 14.4218 50.1115))', 4326))),

  -- Žižkov (zastavěná plocha, s omezením)
  ('730420:340/1', '340/1', 730420, 'Žižkov', 'zastavěná plocha a nádvoří', 13, 310, true,
   ST_Multi(ST_GeomFromText('POLYGON((14.4618 50.0855, 14.4624 50.0855, 14.4624 50.0859, 14.4618 50.0859, 14.4618 50.0855))', 4326)))

ON CONFLICT (parcela_id) DO NOTHING;
