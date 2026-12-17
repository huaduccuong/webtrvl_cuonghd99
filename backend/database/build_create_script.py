"""
Gộp toàn bộ script trong migrations/, procedures/, seed/ thành một file create_database.sql
để chạy tay trong SSMS (F5) khi không muốn để API tự tạo database.

Chạy lại mỗi khi thêm hoặc sửa script:   python build_create_script.py
"""
import re
from pathlib import Path

ROOT = Path(__file__).parent
DB_NAME = "TravelSite"


def scripts(folder: str):
    return sorted((ROOT / folder).rglob("*.sql"), key=lambda p: p.relative_to(ROOT).as_posix())


def main() -> None:
    parts = [
        "-- =============================================================",
        "-- create_database.sql  (FILE TỰ SINH, đừng sửa tay)",
        "-- Tạo database TravelSite đầy đủ: bảng, stored procedure, dữ liệu mẫu.",
        "-- Mở trong SSMS và bấm F5. Chạy được trên SQL Server 2019 trở lên.",
        "-- Tài khoản admin được API tạo ở lần chạy đầu (cần băm mật khẩu bằng C#).",
        "-- Sinh lại bằng: python build_create_script.py",
        "-- =============================================================",
        f"IF DB_ID(N'{DB_NAME}') IS NULL CREATE DATABASE [{DB_NAME}];",
        "GO",
        f"USE [{DB_NAME}];",
        "GO",
        "SET XACT_ABORT ON;",
        "SET QUOTED_IDENTIFIER ON;",
        "IF OBJECT_ID(N'dbo.SchemaVersions', N'U') IS NOT NULL",
        "BEGIN",
        "    IF OBJECT_ID(N'dbo.SchemaVersions_vch', N'U') IS NOT NULL",
        "        THROW 50000, N'Có hai bảng lịch sử migration.', 1;",
        "    EXEC sys.sp_rename N'dbo.SchemaVersions', N'SchemaVersions_vch', N'OBJECT';",
        "END;",
        "IF OBJECT_ID(N'dbo.SchemaVersions_vch', N'U') IS NULL",
        "    CREATE TABLE dbo.SchemaVersions_vch (",
        "        ScriptName NVARCHAR(255) NOT NULL CONSTRAINT PK_SchemaVersions PRIMARY KEY,",
        "        AppliedAt  DATETIME2(3)  NOT NULL CONSTRAINT DF_SchemaVersions_AppliedAt DEFAULT (SYSUTCDATETIME())",
        "    );",
        "GO",
    ]

    for path in scripts("migrations"):
        name = path.relative_to(ROOT).as_posix()
        body = path.read_text(encoding="utf-8")
        batches = re.split(r"^\s*GO\s*(?:--.*)?$", body, flags=re.MULTILINE | re.IGNORECASE)
        parts += [
            f"-- >>> {name}",
            f"IF NOT EXISTS (SELECT 1 FROM dbo.SchemaVersions_vch WHERE ScriptName = N'{name}')",
            "BEGIN",
            "    BEGIN TRANSACTION;",
            # Chạy từng batch để CREATE PROCEDURE đứng đầu batch và không đưa GO vào SQL động.
            *["    EXEC (N'" + batch.strip().replace("'", "''") + "');" for batch in batches if batch.strip()],
            f"    INSERT dbo.SchemaVersions_vch (ScriptName) VALUES (N'{name}');",
            "    COMMIT TRANSACTION;",
            "END",
            "GO",
        ]

    for folder in ("procedures", "seed"):
        for path in scripts(folder):
            parts += [f"-- >>> {path.relative_to(ROOT).as_posix()}", path.read_text(encoding="utf-8").strip(), "GO"]

    out = ROOT / "create_database.sql"
    out.write_text("\n".join(parts) + "\n", encoding="utf-8-sig")  # có BOM để SSMS đọc đúng tiếng Việt
    print(f"Đã ghi {out}")


if __name__ == "__main__":
    main()
