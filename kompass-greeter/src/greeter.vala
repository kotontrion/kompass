namespace KompassGreeter {
[GtkTemplate(ui = "/net/kotontrion/kompass-greeter/ui/greeter.ui")]
public class Greeter : Gtk.Box {
  public Login login { get; construct; }
  public AstalBattery.Device? battery { get; private set; }

  private Gtk.DropDown? user_selector = null;

  [GtkChild]
  private unowned Kompass.LoginCard card;
  [GtkChild]
  private unowned Gtk.DropDown session_selector;

  public Greeter(Login login) {
    Object(login: login);
  }

  [GtkCallback]
  public bool battery_available(AstalBattery.Device? device) {
    return device != null && device.is_battery;
  }

  [GtkCallback]
  public string battery_label(double percentage) {
    return "%.0f%%".printf(percentage * 100);
  }

  [GtkCallback]
  private void on_submit(string response) {
    if (login.state == LoginState.PROMPT) {
      login.respond(response);
    } else {
      login.begin();
    }
  }

  [GtkCallback]
  private void on_suspend() {
    request_power.begin("Suspend");
  }

  [GtkCallback]
  private void on_reboot() {
    request_power.begin("Reboot");
  }

  [GtkCallback]
  private void on_power_off() {
    request_power.begin("PowerOff");
  }

  private async void request_power(string method) {
    try {
      yield Power.request(method);
    } catch (Error e) {
      DBusError.strip_remote_error(e);
      login.show_message(e.message, true);
    }
  }

  private void update_state() {
    var idle = login.state == LoginState.IDLE;
    var prompting = login.state == LoginState.PROMPT;

    card.prompt_text = login.prompt_text;
    card.prompt_secret = login.prompt_secret;
    card.prompt_visible = prompting || (login.state == LoginState.WAITING && card.prompt_visible);
    card.input_enabled = idle || prompting;

    session_selector.sensitive = login.state != LoginState.STARTING;
    if (user_selector != null) {
      user_selector.sensitive = idle || prompting;
    }
  }

  private void setup_users() {
    var users = Application.instance.users;
    if (users.length < 2) {
      return;
    }

    user_selector = new Gtk.DropDown.from_strings(users);
    for (var i = 0; i < users.length; i++) {
      if (users[i] == login.username) {
        user_selector.selected = i;
      }
    }
    user_selector.notify["selected"].connect(() => {
      Application.instance.select_user(users[user_selector.selected]);
      Idle.add(() => {
        card.grab_focus();
        return Source.REMOVE;
      });
    });
    card.user_widget = user_selector;
  }

  private void setup_sessions() {
    var sessions = Application.instance.sessions;
    string[] names = {};
    foreach (unowned var session in sessions) {
      names += session.name;
    }

    session_selector.model = new Gtk.StringList(names);
    session_selector.visible = sessions.length > 0;
    update_session();
    session_selector.notify["selected"].connect(() => {
      if (session_selector.selected < sessions.length) {
        login.session = sessions[session_selector.selected];
      }
    });
  }

  private void update_session() {
    uint index = 0;
    if (login.session != null && Application.instance.sessions.find(login.session, out index)) {
      session_selector.selected = index;
    }
  }

  construct {
    battery = AstalBattery.Device.get_default();

    setup_users();
    setup_sessions();

    login.notify["state"].connect(update_state);
    login.notify["session"].connect(update_session);
    update_state();
  }
}
}
