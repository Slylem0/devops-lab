#!/usr/bin/env bash
# Crea y maneja una máquina virtual Debian con QEMU/KVM.
# Uso: ./vm.sh up | down | status | console | destroy
set -euo pipefail
cd "$(dirname "$0")"
VM=.vm
BASE_URL=https://cloud.debian.org/images/cloud/trixie/latest
IMAGE=debian-13-genericcloud-amd64.qcow2
SSH_PORT=2222   # puerto local -> 22 de la VM
WEB_PORT=8088   # puerto local -> 80 de la VM

running() { [[ -f $VM/pid ]] && kill -0 "$(cat $VM/pid)" 2>/dev/null; }

prepare() {
  mkdir -p $VM/seed
  if [[ ! -f $VM/$IMAGE ]]; then
    curl -fL --no-progress-meter -o "$VM/$IMAGE.part" "$BASE_URL/$IMAGE"
    # Comprueba la imagen con la suma publicada por Debian.
    want=$(curl -fsSL "$BASE_URL/SHA512SUMS" | awk -v f="$IMAGE" '$2==f{print $1}')
    [[ -n $want ]] || { echo "No encontré la suma de $IMAGE"; exit 1; }
    echo "$want  $VM/$IMAGE.part" | sha512sum -c --quiet
    mv "$VM/$IMAGE.part" "$VM/$IMAGE"
  fi
  # Llave exclusiva de esta VM. No sale de la carpeta .vm.
  [[ -f $VM/key ]] || ssh-keygen -q -t ed25519 -N '' -C devops-lab -f $VM/key
  # Disco propio que solo guarda las diferencias con la imagen base.
  [[ -f $VM/disk.qcow2 ]] || qemu-img create -q -f qcow2 -b "$IMAGE" -F qcow2 $VM/disk.qcow2 10G
  # cloud-init: crea el usuario "ops" y le instala la llave pública.
  printf 'instance-id: devops-lab-1\nlocal-hostname: lab\n' > $VM/seed/meta-data
  cat > $VM/seed/user-data <<YAML
#cloud-config
users:
  - name: ops
    shell: /bin/bash
    sudo: "ALL=(ALL) NOPASSWD:ALL"
    ssh_authorized_keys:
      - $(cat $VM/key.pub)
ssh_pwauth: false
YAML
  uv run -q --no-project --with pycdlib python make_seed.py $VM/seed $VM/seed.iso
}

case "${1:-}" in
  up)
    running && { echo "La VM ya está encendida."; exit 0; }
    prepare
    rm -f $VM/console.log
    qemu-system-x86_64 -name devops-lab -machine q35,accel=kvm -cpu host -smp 2 -m 768 \
      -drive file=$VM/disk.qcow2,if=virtio \
      -drive file=$VM/seed.iso,media=cdrom,readonly=on \
      -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22,hostfwd=tcp:127.0.0.1:$WEB_PORT-:80" \
      -device virtio-net-pci,netdev=n0 \
      -display none -serial file:$VM/console.log \
      -pidfile $VM/pid -daemonize
    echo -n "Esperando el arranque"
    for _ in $(seq 60); do
      grep -q 'login:' $VM/console.log 2>/dev/null && { echo " listo."; exit 0; }
      echo -n .; sleep 1
    done
    echo " no terminó en 60 s. Revisa ./vm.sh console"; exit 1 ;;
  down)
    running || { echo "La VM está apagada."; exit 0; }
    kill "$(cat $VM/pid)"; echo "VM apagada." ;;
  status) running && echo encendida || echo apagada ;;
  console) tail -n 40 $VM/console.log ;;
  destroy) "$0" down; rm -f $VM/disk.qcow2 $VM/seed.iso $VM/console.log $VM/known_hosts; echo "Disco borrado." ;;
  *) sed -n 2,3p "$0"; exit 1 ;;
esac
