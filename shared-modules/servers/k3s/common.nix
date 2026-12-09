{ ... }:

{
  services = {
    k3s = {
      enable = true;
      role = "server";
      gracefulNodeShutdown.enable = true;
    };

    tailscale.extraSetFlags = [ "--ssh" ];
  };

  # explicitly enable firewall, even though it's default
  networking.firewall = {
    enable = true;
    trustedInterfaces = [
      "tailscale0"
      "cni0"
      "flannel.1"
    ];
    allowedTCPPorts = [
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
