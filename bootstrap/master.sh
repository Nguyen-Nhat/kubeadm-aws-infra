#!/bin/bash
set -e

echo "=== Update OS ==="
apt-get update -y
apt-get upgrade -y

echo "=== Install common tool ==="
apt-get install -y vim curl apt-transport-https ca-certificates gpg bash-completion

echo "=== Configure vim ==="
echo "export EDITOR=vim" >> /home/ubuntu/.bashrc
echo "set -o vi" >> /home/ubuntu/.bashrc
cat << 'EOF' >> /home/ubuntu/.vimrc
set tabstop=4
set shiftwidth=4
set expandtab
set number
set numberwidth=2
set signcolumn=no
EOF

echo "=== Configure alias ==="
cat << 'EOF' >> /home/ubuntu/.bashrc
alias k='kubectl'
alias kg='k get'
alias kgp='kg pod'
alias kgd='kg deployment'
alias kgr='kg replicaset'
alias ka='k apply'
alias kdel='k delete'
alias kdes='k describe'
alias tf='terraform'
source <(kubectl completion bash)
EOF

chown ubuntu:ubuntu /home/ubuntu/.bashrc /home/ubuntu/.vimrc

echo "=== Install containerd ==="
apt-get install -y containerd

echo "=== Load and persist kernel modules ==="
tee /etc/modules-load.d/containerd.conf <<EOF
overlay
br_netfilter
EOF

modprobe overlay
modprobe br_netfilter

echo "=== sysctl params for Kubernetes ==="
tee /etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables=1
net.ipv4.ip_forward=1
net.bridge.bridge-nf-call-ip6tables=1
EOF
sysctl --system

echo "=== Fix containerd ==="
mkdir -p /etc/containerd
containerd config default | tee /etc/containerd/config.toml >/dev/null
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

systemctl enable containerd
systemctl restart containerd

echo "=== Install Kubernetes packages ==="
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.34/deb/Release.key \
  | gpg --dearmor -o /usr/share/keyrings/kubernetes-archive-keyring.gpg

echo "deb [signed-by=/usr/share/keyrings/kubernetes-archive-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.34/deb/ /" \
  | tee /etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y kubeadm=1.34.1-1.1 kubelet=1.34.1-1.1 kubectl=1.34.1-1.1
apt-mark hold kubelet kubeadm kubectl
systemctl enable kubelet

echo "=== Disable swap ==="
swapoff -a
sed -i '/ swap / s/^/#/' /etc/fstab

echo "=== Setup control plane ==="
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

PRIVATE_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/local-ipv4)

PUBLIC_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-ipv4)

kubeadm init \
  --pod-network-cidr=192.168.0.0/16 \
  --apiserver-advertise-address=$PRIVATE_IP \
  --apiserver-cert-extra-sans=$PUBLIC_IP

echo "=== Kubeconfig for ubuntu ==="
mkdir -p /home/ubuntu/.kube
cp /etc/kubernetes/admin.conf /home/ubuntu/.kube/config
chown ubuntu:ubuntu /home/ubuntu/.kube/config
chmod 600 /home/ubuntu/.kube/config

echo "=== Waiting for Kubernetes API to be ready ==="
export KUBECONFIG=/etc/kubernetes/admin.conf
until [ "$(kubectl get --raw=/healthz 2>/dev/null)" = "ok" ]; do
  echo "Waiting for kube-apiserver (healthz): $(kubectl get --raw=/healthz)"
  sleep 5
done

echo "=== Install Calico CNI ==="
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.2/manifests/calico.yaml

echo "=== MASTER NODE READY ==="

echo "=== Generate worker join command ==="
kubeadm token create --print-join-command > /home/ubuntu/join.sh
