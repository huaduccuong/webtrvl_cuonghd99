import ftplib
import json
import os
import ssl
import subprocess
import sys
import tempfile
import time
from pathlib import Path, PurePosixPath
from urllib.parse import quote
from urllib.request import urlopen

FTP_HOST = "vt-plesk-winhosting-03.vinahost.org"
SITE = "https://www.sieunhieuvoucher.io.vn"
OFFLINE = "app_offline.htm"
SERVER_FILES = {"web.config", "appsettings.json", "app_data", OFFLINE}


def connect():
    ftp = ftplib.FTP_TLS(context=ssl.create_default_context(), timeout=20)
    ftp.connect(FTP_HOST)
    ftp.login(os.environ["VINA_FTPS_USERNAME"], os.environ["VINA_FTPS_PASSWORD"])
    ftp.prot_p()
    return ftp


def names(ftp, directory="."):
    try:
        entries = ftp.nlst(directory)
    except ftplib.error_perm as error:
        if not str(error).startswith("550"):
            raise
        # IIS FTP can report an empty directory as 550.
        current = ftp.pwd()
        ftp.cwd(directory)
        ftp.cwd(current)
        return set()
    return {PurePosixPath(entry).name for entry in entries} - {"", ".", ".."}


def transfer_config(remote):
    user = f"{os.environ['VINA_FTPS_USERNAME']}:{os.environ['VINA_FTPS_PASSWORD']}"
    return [
        f"user = {json.dumps(user)}", "ssl-reqd", "silent", "show-error",
        "connect-timeout = 10", "max-time = 50", "retry = 2",
        f"url = {json.dumps(f'ftp://{FTP_HOST}/{quote(remote)}')}",
    ]


def transfer(config, *, read=False):
    return subprocess.run(
        ["curl", "--config", "-"], input="\n".join(config).encode("utf-8"),
        stdout=subprocess.PIPE if read else None, check=True,
    ).stdout


def upload(files):
    config = ["fail-early", "parallel", "parallel-max = 5"]
    for index, (local, remote) in enumerate(files):
        if index:
            config.append("next")
        config.extend(transfer_config(remote))
        config.extend(["ftp-create-dirs", f"upload-file = {json.dumps(str(local), ensure_ascii=False)}"])
    transfer(config)


def remove_staging(ftp, path):
    for name in names(ftp, path):
        child = f"{path}/{name}"
        try:
            ftp.delete(child)
        except ftplib.error_perm as error:
            if not str(error).startswith("550"):
                raise
            remove_staging(ftp, child)
    ftp.rmd(path)


def rename(ftp, source, destination):
    for attempt in range(5):
        try:
            ftp.rename(source, destination)
            return
        except ftplib.error_perm as error:
            if not str(error).startswith("550") or attempt == 4:
                raise
            time.sleep(2)


def set_offline(ftp, marker, *, enabled):
    if OFFLINE in names(ftp):
        if transfer(transfer_config(OFFLINE), read=True) != marker.read_bytes():
            raise RuntimeError("An unrelated maintenance file is present.")
        if not enabled:
            ftp.delete(OFFLINE)
            return
    elif enabled:
        upload([(marker, OFFLINE)])
    if enabled:
        # Give IIS time to release loaded Windows DLLs.
        time.sleep(10)


def get_json(path):
    with urlopen(f"{SITE}{path}", timeout=8) as result:
        return json.load(result)


def verify(site_commit=None):
    for attempt in range(10):
        try:
            if get_json("/health").get("status") != "ok":
                raise RuntimeError("Health check did not return ok.")
            if not isinstance(get_json("/api/v1/articles?page=1&pageSize=1")["items"], list):
                raise RuntimeError("The articles endpoint did not return a list.")
            if site_commit and get_json(f"/release.json?v={site_commit}")["commit"] != site_commit:
                raise RuntimeError("The site is serving a different release.")
            return
        except (OSError, KeyError, ValueError, RuntimeError):
            if attempt == 9:
                raise
            time.sleep(5)


def restore(ftp, release_names, payload, backup):
    installed = names(ftp)
    saved = names(ftp, backup)
    staged = names(ftp, payload)
    for name in reversed(release_names):
        if name in installed and name not in staged:
            rename(ftp, name, f"{payload}/{name}")
        if name in saved:
            rename(ftp, f"{backup}/{name}", name)


def deploy(release, marker):
    missing = [key for key in ("VINA_FTPS_USERNAME", "VINA_FTPS_PASSWORD") if not os.environ.get(key)]
    if missing:
        raise RuntimeError(f"Missing GitHub Actions secrets: {', '.join(missing)}")
    for required in ("TravelSite.Api.dll", "wwwroot/index.html", "database/migrations"):
        if not (release / required).exists():
            raise RuntimeError(f"Publish output is missing {required}.")

    commit = os.environ["GITHUB_SHA"]
    run = f"{os.environ['GITHUB_RUN_ID']}-{os.environ['GITHUB_RUN_ATTEMPT']}"
    stage = f"App_Data/dauchan-deploy-{run}"
    payload, backup = f"{stage}/release", f"{stage}/previous"
    (release / "wwwroot" / "release.json").write_text(json.dumps({"commit": commit}), encoding="utf-8")
    files = [
        item for item in sorted(release.iterdir())
        if item.name.lower() not in SERVER_FILES and item.suffix.lower() != ".pdb"
        and not item.name.lower().startswith("appsettings.")
    ]
    release_names = [item.name for item in files]
    marker.write_text(f"<meta charset=utf-8>Dau Chan dang cap nhat. ({run})", encoding="utf-8")
    transfers = [
        (file, f"{payload}/{file.relative_to(release).as_posix()}")
        for item in files for file in ([item] if item.is_file() else item.rglob("*"))
        if file.is_file()
    ]

    verify()
    started = False
    staged = False
    clean = False
    try:
        with connect() as ftp:
            live = names(ftp)
            if not {"web.config", "App_Data", "TravelSite.Api.dll"}.issubset(live) or OFFLINE in live:
                raise RuntimeError("The FTPS root is not the running IIS site.")
            ftp.mkd(stage)
            staged = True
            ftp.mkd(payload)
            ftp.mkd(backup)
        upload(transfers)
        print("Release uploaded to private staging.", flush=True)
        with connect() as ftp:
            live = names(ftp)
            if OFFLINE in live:
                raise RuntimeError("The site entered maintenance during staging.")
            started = True
            set_offline(ftp, marker, enabled=True)
            for name in release_names:
                if name in live:
                    rename(ftp, name, f"{backup}/{name}")
                rename(ftp, f"{payload}/{name}", name)
            set_offline(ftp, marker, enabled=False)
        verify(commit)
        print(f"Verified release {commit} over HTTPS.", flush=True)
        clean = True
    except BaseException:
        if started:
            print("Deployment did not verify. Restoring the previous site files.", flush=True)
            with connect() as ftp:
                set_offline(ftp, marker, enabled=True)
                restore(ftp, release_names, payload, backup)
                set_offline(ftp, marker, enabled=False)
            verify()
        clean = True
        raise
    finally:
        if staged and clean:
            try:
                with connect() as ftp:
                    remove_staging(ftp, stage)
            except ftplib.all_errors as error:
                print(f"Could not clean the deployment's private staging folder: {error}", flush=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        deploy(Path(sys.argv[1]), Path(directory) / OFFLINE)
