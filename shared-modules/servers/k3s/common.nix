{ lib, ... }:

{

  # TODO: secrets management for token

  # for now, initial node gets, saved in password manager
  #   head -c 32 /dev/urandom | base64 | sudo tee /etc/rancher/k3s/token >
  # /dev/null
  # sudo chmod 600 /etc/rancher/k3s/token
  services = {
    k3s = {
      enable = true;
      role = lib.mkDefault "server";
      gracefulNodeShutdown.enable = true;
      tokenFile = "/etc/rancher/k3s/token";
    };

    tailscale.extraSetFlags = [ "--ssh" ];
  };

  # explicitly enable firewall, even though it's default
  networking.firewall = {
    enable = true;
    trustedInterfaces = [
      # unnecessary since we connect over LAN:
      # "tailscale0"
      "cni0"
      "flannel.1"
    ];
    allowedTCPPorts = [
      80 # ingress HTTP
      443 # ingress HTTPS
      2379 # etcd client
      2380 # etcd peer
      6443 # apiserver
      10250 # kubelet metrics
    ];
    allowedUDPPorts = [
      8472 # flannel VXLAN
      51820 # Flannel WireGuard IPv4 backend (if switching from VXLAN)
      51821 # Flannel WireGuard IPv6 backend (if switching from VXLAN with IPv6)
    ];
    extraCommands = ''
      iptables -A nixos-fw -s 10.42.0.0/16 -j ACCEPT # pods
      iptables -A nixos-fw -s 10.43.0.0/16 -j ACCEPT # services
    '';
  };
}
