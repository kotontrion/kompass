[GtkTemplate(ui = "/net/kotontrion/kompass-bar/ui/qs.ui")]
public class KompassBar.Qs : Gtk.Box {
  public AstalWp.Wp wp { get; private set; }
  public AstalBattery.Device battery { get; private set; }
  public AstalNetwork.Network network { get; private set; }
  public AstalBluetooth.Bluetooth bluetooth { get; private set; }
  public AstalNotifd.Notifd notifd { get; private set; }
  public AstalMpris.Mpris mpris { get; private set; }
  public AstalPowerProfiles.PowerProfiles power_profile {get; private set; }
  public AstalBrightness.Brightness brightness { get; private set; }

  private SimpleActionGroup actions;
  private int count = 0;
  private uint brightness_timeout = 0;
  
  private Settings settings;
  public string active_theme { get; set; }
  
  public Kompass.ScreenRecorder recorder { get; set; default = Kompass.ScreenRecorder.get_default(); }

  [GtkChild]
  private unowned Kompass.Svg notif_svg;

  [GtkChild]
  private unowned Gtk.Popover popover;

  [GtkChild]
  private unowned Adw.NavigationView nav_view;

  [GtkChild]
  private unowned Gtk.Revealer rev_volume;

  [GtkChild]
  private unowned Gtk.Revealer rev_brightness;

  [GtkChild]
  private unowned Adw.Carousel players;

  [GtkCallback]
  public string battery_label(double percentage) {
    return "%.0f%%".printf(percentage * 100);
  }

  [GtkCallback]
  public string recorder_icon(bool recording) {
    return recording ? "media-record-symbolic" : "video-display-symbolic";
  }

  [GtkCallback]
  private uint volume_to_state(double volume, bool mute) {
    return Kompass.IconUtils.volume_to_state(volume, mute);
  }

  [GtkCallback]
  private uint wifi_icon_to_state(string icon_name) {
    return Kompass.IconUtils.wifi_icon_to_state(icon_name);
  }

  [GtkCallback]
  private uint bluetooth_to_state(bool powered, bool connected) {
    return Kompass.IconUtils.bluetooth_to_state(powered, connected);
  }

  [GtkCallback]
  public string get_visible_child_name(List<AstalMpris.Player> players) {
    if (players.length() > 0) {
      return "music";
    }
    return "empty";
  }

  [GtkCallback]
  public void open_settings() {
    try {
      Process.spawn_async("/",
                          { "bash", "-c", "XDG_CURRENT_DESKTOP=gnome gnome-control-center" },
                          null,
                          SpawnFlags.SEARCH_PATH,
                          null,
                          null);
    }
    catch (GLib.SpawnError e) {
      warning("Could not open settings app: %s\n", e.message);
    }
  }

  [GtkCallback]
  public void record_right_click() {
    if (recorder.recording) {
      stop_record();
    } else {
      start_record();
    }
  }

  [GtkCallback]
  public void record_click() {
    if (recorder.recording) {
      stop_record();
    } else {
      screenshot();
    }
  }

  private void stop_record() {
    recorder.stop_record();
  }

  private void start_record() {
    recorder.start_record.begin(null);
  }

  private void screenshot() {
    recorder.take_screenshot.begin(null);
  }

  [GtkCallback]
  public void theme_clicked() {
    var scheme = this.settings.get_enum("color-scheme");
    this.settings.set_enum("color-scheme", (scheme + 1)%3);
  }

  [GtkCallback]
  public void power_clicked() {
    var profiles = this.power_profile.profiles;
    for (int i = 0; i < profiles.length; i++) {
      if(profiles[i].profile == this.power_profile.active_profile) {
        var new_profile = profiles[(i + 1) % profiles.length];
        this.power_profile.active_profile = new_profile.profile;
        break;
      }
    }

  }

  [GtkCallback]
  public string bluetooth_icon_name(bool connected) {
    return connected
           ? "bluetooth-active-symbolic"
           : "bluetooth-disabled-symbolic";
  }

  [GtkCallback]
  public bool notification_icon_visible(List notifications) {
    return notifications.length() > 0;
  }

  [GtkCallback]
  public string notification_dnd_icon(bool dnd) {
    return dnd
           ? "notifications-disabled-symbolic"
           : "user-available-symbolic";
  }

  [GtkCallback]
  public void popup() {
    nav_view.pop_to_tag("dashboard");
    popover.popup();
  }

  [GtkCallback]
  public void on_bt_clicked() {
    this.bluetooth.adapter.powered = !this.bluetooth.adapter.powered;
  }

  [GtkCallback]
  public void on_bt_arrow_clicked() {
    nav_view.push_by_tag("bluetooth");
  }

  [GtkCallback]
  public void on_audio_clicked() {
    this.wp.audio.default_speaker.mute = !this.wp.audio.default_speaker.mute;
  }

  [GtkCallback]
  public void on_audio_arrow_clicked() {
    nav_view.push_by_tag("audio");
  }

  [GtkCallback]
  public void on_notif_clicked() {
    this.notifd.dont_disturb = !this.notifd.dont_disturb;
  }

  [GtkCallback]
  public void on_notif_arrow_clicked() {
    nav_view.push_by_tag("notifications");
  }

  [GtkCallback]
  public void on_wifi_clicked() {
    this.network.wifi.enabled = !this.network.wifi.enabled;
  }

  [GtkCallback]
  public void on_wifi_arrow_clicked() {
    nav_view.push_by_tag("wifi");
  }

  [GtkCallback]
  public bool on_scroll(Gtk.EventControllerScroll scroll, double dx, double dy) {
    double delta = dy > 0 ? -0.03 : 0.03;

    this.wp.audio.default_speaker.volume += delta;
    return true;
  }

  [GtkCallback]
  public uint brightness_to_state(float brightness) {
    return Kompass.IconUtils.brightness_to_state(brightness);
  }

  [GtkCallback]
  public bool has_backlight(uint max_brightness) {
    return max_brightness > 0;
  }

  [GtkCallback]
  public void on_display_arrow_clicked() {
    nav_view.push_by_tag("display");
  }

  [GtkCallback]
  public bool on_brightness_scroll(Gtk.EventControllerScroll scroll, double dx, double dy) {
    if (dy != 0) {
      var screen = this.brightness.screen;
      float delta = dy > 0 ? -0.05f : 0.05f;
      screen.brightness = (screen.brightness + delta).clamp(0.01f, 1.0f);
    }
    return true;
  }

  private void show_brightness() {
    rev_brightness.reveal_child = true;
    if (this.brightness_timeout != 0) {
      GLib.Source.remove(this.brightness_timeout);
    }
    this.brightness_timeout = GLib.Timeout.add(2000, () => {
      this.brightness_timeout = 0;
      rev_brightness.reveal_child = false;
      return GLib.Source.REMOVE;
    });
  }

  private void on_player_added(AstalMpris.Player player) {
    this.players.append(new Kompass.Player(player));
  }

  private void on_player_removed(AstalMpris.Player player) {
    for (int i = 0; i < this.players.n_pages; i++) {
      Kompass.Player p = (Kompass.Player)this.players.get_nth_page(i);
      if (p.player == player) {
        this.players.remove(p);
      }
    }
  }

  construct {
    this.wp = AstalWp.get_default();
    this.battery = AstalBattery.get_default();
    this.network = AstalNetwork.get_default();
    this.bluetooth = AstalBluetooth.get_default();
    this.notifd = AstalNotifd.get_default();
    this.mpris = AstalMpris.get_default();
    this.power_profile = AstalPowerProfiles.get_default();
    this.brightness = AstalBrightness.get_default();

    this.settings = new Settings("org.gnome.desktop.interface");
    settings.bind("color-scheme", this, "active-theme", SettingsBindFlags.DEFAULT);

    this.notifd.notified.connect(() => {
      this.notif_svg.state = 1;
      this.notif_svg.state = 0;
    });

    this.wp.audio.default_speaker.notify["volume"].connect(() => {
      this.count++;
      rev_volume.reveal_child = true;
      GLib.Timeout.add(2000, () => {
        if (--this.count == 0) {
          rev_volume.reveal_child = false;
        }
        return GLib.Source.REMOVE;
      });
    });

    this.brightness.screen.notify["brightness"].connect(() => this.show_brightness());

    this.mpris.players.@foreach((p) => this.on_player_added(p));
    this.mpris.player_added.connect((p) => this.on_player_added(p));
    this.mpris.player_closed.connect((p) => this.on_player_removed(p));

    this.actions = new GLib.SimpleActionGroup();

    var sd_action = new SimpleAction("shutdown", null);
    sd_action.activate.connect(val => {
      try {
        Process.spawn_async("/",
                            { "systemctl", "poweroff" },
                            null,
                            SpawnFlags.SEARCH_PATH,
                            null,
                            null);
      }
      catch (GLib.SpawnError e) {
        warning("Could not open settings app: %s\n", e.message);
      }
    });
    this.actions.add_action(sd_action);

    var rb_action = new SimpleAction("reboot", null);
    rb_action.activate.connect(val => {
      try {
        Process.spawn_async("/",
                            { "systemctl", "reboot" },
                            null,
                            SpawnFlags.SEARCH_PATH,
                            null,
                            null);
      }
      catch (GLib.SpawnError e) {
        warning("Could not open settings app: %s\n", e.message);
      }
    });
    this.actions.add_action(rb_action);

    var suspend_action = new SimpleAction("suspend", null);
    suspend_action.activate.connect(val => {
      try {
        Process.spawn_async("/",
                            { "systemctl", "suspend" },
                            null,
                            SpawnFlags.SEARCH_PATH,
                            null,
                            null);
      }
      catch (GLib.SpawnError e) {
        warning("Could not open settings app: %s\n", e.message);
      }
    });
    this.actions.add_action(suspend_action);

    var logout_action = new SimpleAction("logout", null);
    logout_action.activate.connect(val => {
      try {
        Process.spawn_async("/",
                            { "bash", "-c", "loginctl terminate-user $USER" },
                            null,
                            SpawnFlags.SEARCH_PATH,
                            null,
                            null);
      }
      catch (GLib.SpawnError e) {
        warning("Could not open settings app: %s\n", e.message);
      }
    });
    this.actions.add_action(logout_action);

    var lock_action = new SimpleAction("lock", null);
    lock_action.activate.connect(val => {
      try {
        Process.spawn_async("/",
                            { "kompass-lock" },
                            null,
                            SpawnFlags.SEARCH_PATH,
                            null,
                            null);
      }
      catch (GLib.SpawnError e) {
        warning("Could not start kompass-lock lockscreen: %s\n", e.message);
      }
    });
    this.actions.add_action(lock_action);

    this.insert_action_group("pm", this.actions);
  }
}
