namespace KompassGreeter {
public class State : Object {
  private const string FOLDER = "/var/cache/kompass-greeter";
  private const string GROUP_LAST = "last";
  private const string GROUP_SESSIONS = "sessions";

  private KeyFile file = new KeyFile();
  private string path = Path.build_filename(FOLDER, "state.ini");

  construct {
    try {
      file.load_from_file(path, KeyFileFlags.NONE);
    } catch (Error e) {
      debug("could not load %s: %s\n", path, e.message);
    }
  }

  private string? lookup(string group, string key) {
    try {
      return file.get_string(group, key);
    } catch (KeyFileError e) {
      return null;
    }
  }

  public string? get_user() {
    return lookup(GROUP_LAST, "user");
  }

  public string? get_session(string user) {
    return lookup(GROUP_SESSIONS, user);
  }

  public void save(string user, string session) {
    file.set_string(GROUP_LAST, "user", user);
    file.set_string(GROUP_SESSIONS, user, session);
    try {
      file.save_to_file(path);
    } catch (FileError e) {
      warning("could not save %s: %s\n", path, e.message);
    }
  }
}
}
