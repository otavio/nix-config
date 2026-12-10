{ config, ... }:

{
  sops.secrets."wireguard/micro/private-key" = { };
  networking.wireguard = {
    useNetworkd = false;

    interfaces = {
      wg0 = {
        ips = [ "192.168.240.3/32" ];

        privateKeyFile = config.sops.secrets."wireguard/micro/private-key".path;

        peers = [
          {
            publicKey = "7poZW/qGM9HyZuKaA7ryP+EEtuK6b4E+G2sMcbNr6iM=";
            allowedIPs = [
              "192.168.0.0/24"
              "192.168.4.0/24"
              "192.168.7.0/24"
              "192.168.61.0/24"
              "192.168.150.0/24"
            ];
            endpoint = "8aff0aba023e.sn.mynetname.net:13231";
            persistentKeepalive = 25;
            dynamicEndpointRefreshSeconds = 30;
          }
        ];
      };
    };
  };
}
