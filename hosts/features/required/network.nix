{
  # Avoid using the ISC-DHCP as we need to use systemd anyway; this reduce memory footprint.
  networking = {
    useNetworkd = true;

    nameservers = [
      "1.1.1.1"
      "1.0.0.1"
    ];
  };

  # NetworkManager manages every link, so systemd-networkd-wait-online has no
  # link to wait for and stalls boot and switch until it times out.
  systemd.network.wait-online.enable = false;
}
