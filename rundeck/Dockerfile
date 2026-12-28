FROM rundeck/rundeck:6.4.1
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv openssh-client \
 && python3 -m venv /opt/ansible && /opt/ansible/bin/pip install --no-cache-dir ansible-core \
 && rm -rf /var/lib/apt/lists/*
USER rundeck
