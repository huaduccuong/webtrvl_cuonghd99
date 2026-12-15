CREATE TABLE dbo.HomeLayouts_vch (
    Id TINYINT NOT NULL CONSTRAINT PK_HomeLayouts_vch PRIMARY KEY,
    SectionsJson NVARCHAR(MAX) NOT NULL,
    Revision INT NOT NULL CONSTRAINT DF_HomeLayouts_Revision DEFAULT (1),
    CONSTRAINT CK_HomeLayouts_Singleton CHECK (Id = 1),
    CONSTRAINT CK_HomeLayouts_Sections CHECK (ISJSON(SectionsJson) = 1 AND LEFT(LTRIM(SectionsJson), 1) = N'[')
);

INSERT dbo.HomeLayouts_vch (Id, SectionsJson)
VALUES (1, N'[{"kind":"hero","enabled":true},{"kind":"categories","enabled":true},{"kind":"featured","enabled":true,"limit":6}]');
