# DevOps Lab: QEMU, Ansible y Rundeck

Un servidor Debian que se crea, se configura y se repara con código, en un solo computador.

```
Rundeck (127.0.0.1:4440) --> Ansible --SSH--> VM Debian en QEMU/KVM
                                              nftables -> nginx:80 -> health.py:9000 (systemd)
```

## Requisitos

Linux con KVM, QEMU, Docker con Compose y [uv](https://docs.astral.sh/uv/).

## Uso

```bash
# 1. Crear y encender la máquina virtual
./vm.sh up

# 2. Instalar Ansible y configurar el servidor
uv venv .venv && uv pip install --python .venv/bin/python ansible-core
cd ansible && ../.venv/bin/ansible-playbook site.yml

# 3. Comprobar
curl http://127.0.0.1:8088/health
```

Corre `site.yml` dos veces: la segunda debe terminar en `changed=0`.

## Rundeck

```bash
cd rundeck && docker compose up -d --build
```

1. Entra a http://127.0.0.1:4440 con `admin` / `admin`. Solo escucha en este equipo.
2. Crea un proyecto.
3. En **Jobs > Upload Definition**, sube los dos archivos de `rundeck/jobs/` en formato YAML.

## Simulacro de incidente

1. Daña el servicio:
   `cd ansible && ../.venv/bin/ansible web -b -m ansible.builtin.systemd_service -a "name=health state=stopped"`
2. Corre **Diagnosticar servidor** en Rundeck. Debe fallar con HTTP 502.
3. Lee los registros y encuentra la causa.
4. Corre **Configurar servidor**. Ansible enciende el servicio.
5. Vuelve a diagnosticar. Debe responder 200.

## Apagar

`./vm.sh down` apaga la máquina y `./vm.sh destroy` borra su disco.
Rundeck se apaga con `docker compose down` dentro de `rundeck/`.

Hecho con ayuda de Claude Code.
