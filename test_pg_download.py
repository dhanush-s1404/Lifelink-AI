import urllib.request
import ssl

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

# Try the PostgreSQL 16 x64 installer
try:
    urllib.request.urlretrieve(
        'https://ftp.postgresql.org/pub/pg/binaries/win/pgadmin/4/v4.30/Windows/pgadmin4-4.30-x64.exe',
        'C:/tmp/pgadmin.exe'
    )
    print('Downloaded pgadmin')
except Exception as e:
    print(f'pgadmin download failed: {e}')

# Try PostgreSQL main installer
try:
    urllib.request.urlretrieve(
        'https://ftp.postgresql.org/pub/pg/binaries/win/16/pgadmin3-1.19.0-x64.exe',
        'C:/tmp/pgadmin3.exe'
    )
    print('Downloaded pgadmin3')
except Exception as e:
    print(f'pgadmin3 download failed: {e}')