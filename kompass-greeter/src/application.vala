namespace KompassGreeter {
public class Application : Adw.Application {
  private const string USER_CSS = "/etc/kompass/greeter.css";

  private const OptionEntry[] OPTIONS = {
    { "version", 'v', OptionFlags.NONE, OptionArg.NONE, null, "Show version and exit", null },
    { null }
  };

  public static Application instance;

  public string[] users { get; private set; }
  public GenericArray<Session> sessions { get; private set; }

  private Login? login = null;
  private State state;

  public Application() {
    Object(
      application_id: "net.kotontrion.kompass.greeter",
      flags: ApplicationFlags.NON_UNIQUE
    );
  }

  construct {
    instance = this;
    add_main_option_entries(OPTIONS);
  }

  public override int handle_local_options(VariantDict options) {
    if (options.contains("version")) {
      print("kompass-greeter version %s\n", Kompass.VERSION);
      return 0;
    }
    return -1;
  }

  public override void startup() {
    base.startup();
    Kompass.init();

    Adw.StyleManager.get_default().set_color_scheme(Adw.ColorScheme.FORCE_DARK);

    var provider = new Gtk.CssProvider();
    provider.load_from_resource("/net/kotontrion/kompass-greeter/style.css");
    Gtk.StyleContext.add_provider_for_display(
      Gdk.Display.get_default(),
      provider,
      Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
    );

    if (FileUtils.test(USER_CSS, FileTest.EXISTS)) {
      var user_provider = new Gtk.CssProvider();
      user_provider.load_from_path(USER_CSS);
      Gtk.StyleContext.add_provider_for_display(
        Gdk.Display.get_default(),
        user_provider,
        Gtk.STYLE_PROVIDER_PRIORITY_USER
      );
    }
  }

  public override void activate() {
    if (login != null) {
      return;
    }

    state = new State();
    users = Users.list();
    sessions = Session.list();

    login = new Login() {
      auto_start = users.length == 1
    };
    login.started.connect(on_started);

    if (users.length > 0) {
      var last_user = state.get_user();
      select_user(last_user != null && last_user in users ? last_user : users[0]);
    } else {
      login.begin();
    }

    var window = new Adw.ApplicationWindow(this) {
      title = "Kompass Greeter",
      content = new Greeter(login)
    };
    window.fullscreen();
    window.present();
  }

  public void select_user(string user) {
    var session_id = state.get_session(user);
    Session? selected = sessions.length > 0 ? sessions[0] : null;
    foreach (unowned var session in sessions) {
      if (session.id == session_id) {
        selected = session;
      }
    }
    login.session = selected;
    login.select_user(user);
  }

  private void on_started() {
    state.save(login.username, login.session.id);
    quit();
  }
}
}
