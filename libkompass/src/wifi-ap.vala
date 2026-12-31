[GtkTemplate(ui = "/net/kotontrion/libkompass/ui/wifi-ap.ui")]
public class Kompass.WifiAp : Gtk.ListBoxRow {
  public AstalNetwork.Network network { get; construct; }
  public AstalNetwork.Wifi wifi { get; construct; }
  public AstalNetwork.AccessPoint ap { get; construct; }

  private SimpleActionGroup actions;
  private SimpleAction con_action;

  public bool active { get; set; }
  public string description { get; private set; }

  [GtkChild]
  public unowned Gtk.PopoverMenu context_menu;

  [GtkCallback]
  public void clicked() {
    if (this.active) {
      this.wifi.deactivate_connection.begin();
    } else if (this.ap.connections.length > 0) {
      this.ap.activate.begin(null);
    } else {
      open_wifi_dialog(null);
    }
  }

  [GtkCallback]
  public uint wifi_icon_to_state(string icon_name) {
    return IconUtils.wifi_icon_to_state(icon_name);
  }

  [GtkCallback]
  public void open_menu() {
    context_menu.popup();
  }

  private void open_wifi_dialog(NM.Connection? connection) {
    NM.Connection con;
    if (connection == null) {
      con = NM.SimpleConnection.new();

      con.add_setting(new NM.SettingWireless() {
        ssid = this.ap.ap.ssid
      });
      con.add_setting(new NM.SettingConnection() {
        uuid = NM.Utils.uuid_generate()
      });
    } else {
      con = connection;
    }

    var dialog = new NMA.WifiDialog(this.network.client, con, null, this.ap.ap, false) {
      deletable = false,
      modal = true,
      transient_for = (Gtk.Window)this.get_root()
    };
    dialog.present();

    dialog.response.connect((response) => {
      if (response == Gtk.ResponseType.OK) {
        NM.Device dialog_device;
        NM.AccessPoint dialog_ap;
        var dialog_connection = dialog.get_connection(out dialog_device, out dialog_ap);
        if (connection == null) {
          this.network.client.add_and_activate_connection_async.begin(dialog_connection, dialog_device, dialog_ap.get_path(), null);
        } else {
          connection.replace_settings_from_connection(dialog_connection);
          (connection as NM.RemoteConnection)?.commit_changes(true, null);
        }
      }
      dialog.destroy();
    });
  }

  private void check_active() {
    if (this.ap.ap.client == null) {
      return;
    }

    this.active = wifi.active_access_point?.bssid == this.ap.bssid;

    this.description = this.active
                       ? "connected"
                       : this.ap.connections.length > 0
                       ? "saved"
                       : this.ap.requires_password
                       ? "protected"
                       : "open";
  }

  public WifiAp(AstalNetwork.AccessPoint ap) {
    Object(
      ap: ap,
      wifi: AstalNetwork.get_default().wifi,
      network: AstalNetwork.get_default());
  }

  construct {
    this.actions = new GLib.SimpleActionGroup();

    Signal.connect_object(wifi, "notify::active-access-point", (Callback)check_active, this, ConnectFlags.SWAPPED);
    this.check_active();

    this.con_action = new SimpleAction.stateful("connected", null, new Variant.boolean(this.active));
    this.con_action.change_state.connect(val => {
      this.clicked();
    });
    this.notify["active"].connect(() => {
      this.con_action.set_state(new Variant.boolean(this.active));
    });
    this.actions.add_action(this.con_action);

    var rem_action = new SimpleAction("forget", null);
    rem_action.activate.connect(val => {
      this.ap.connections.foreach(con => {
        con.delete_async.begin(null);
      });
    });
    this.actions.add_action(rem_action);

    var edit_action = new SimpleAction("edit", null);
    edit_action.activate.connect(val => {
      if (this.ap.connections.length > 0) {
        this.open_wifi_dialog(this.ap.connections.get(0));
      } else {
        this.open_wifi_dialog(null);
      }
    });
    this.actions.add_action(edit_action);

    this.insert_action_group("wifi-ap", this.actions);
  }

  public override void dispose() {
    if (this.context_menu != null) {
      this.context_menu.unparent();
    }
    base.dispose();
  }

  public int compare_to(Kompass.WifiAp other) {
    if (this.active != other.active) {
      return (int)other.active - (int)this.active;
    }

    if (this.ap.strength != other.ap.strength) {
      return other.ap.strength - this.ap.strength;
    }

    return strcmp(other.ap.ssid, this.ap.ssid);
  }
}
