{
  # Keep --enable-unsafe-webgpu without Chromium's "unsupported command-line flag"
  # infobar on every window.
  programs.chromium = {
    enable = true;
    extraOpts = {
      CommandLineFlagSecurityWarningsEnabled = false;
      # Google Chat plays videos in a youtube.googleapis.com iframe that loads
      # them from chat.google.com, which needs third-party cookies.
      CookiesAllowedForUrls = [ "[*.]google.com" ];
    };
  };
}
