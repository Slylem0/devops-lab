"""Empaqueta los datos de cloud-init en un ISO con la etiqueta 'cidata'."""
import sys
from pathlib import Path

import pycdlib

source, target = Path(sys.argv[1]), sys.argv[2]
iso = pycdlib.PyCdlib()
iso.new(interchange_level=3, joliet=3, rock_ridge="1.09", vol_ident="cidata")
for number, name in enumerate(("meta-data", "user-data")):
    iso.add_file(str(source / name), f"/FILE{number}.;1", rr_name=name, joliet_path=f"/{name}")
iso.write(target)
iso.close()
