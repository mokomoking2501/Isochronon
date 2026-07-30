///|
pub fn package_id() -> String {
  "lockwire/scenario"
}

///|
pub(all) suberror ScenarioError {
  InvalidScenario(String)
} derive(Eq, Debug)

///|
pub(all) enum ScenarioWait {
  WaitUntil(@clock.DomainInstant)
  WaitForEvent(String)
} derive(Eq, Debug)

///|
pub(all) enum ScenarioPoll[T] {
  ProcessReady(T)
  ProcessWaiting(ScenarioWait)
  ProcessFailed(String)
} derive(Eq, Debug)

///|
/// A resumable process. The caller owns scheduling and invokes poll only when
/// its explicit wait condition may have become ready.
pub struct ScenarioProcess[T] {
  priv name : String
  priv poll_fn : (@clock.DomainInstant) -> ScenarioPoll[T]
  priv mut domain : @clock.DomainId?
  priv mut terminal : Bool
}

///|
pub fn[T] ScenarioProcess::new(
  name~ : String,
  poll_fn~ : (@clock.DomainInstant) -> ScenarioPoll[T],
) -> ScenarioProcess[T] raise ScenarioError {
  if name == "" {
    raise InvalidScenario("scenario process name must not be empty")
  }
  { name, poll_fn, domain: None, terminal: false }
}

///|
pub fn[T] ScenarioProcess::name(self : ScenarioProcess[T]) -> String {
  self.name
}

///|
pub fn[T] ScenarioProcess::is_terminal(self : ScenarioProcess[T]) -> Bool {
  self.terminal
}

///|
pub fn[T] ScenarioProcess::poll(
  self : ScenarioProcess[T],
  now : @clock.DomainInstant,
) -> ScenarioPoll[T] {
  if self.terminal {
    return ProcessFailed("scenario process already reached terminal")
  }
  match self.domain {
    None => self.domain = Some(now.domain())
    Some(domain) =>
      if domain != now.domain() {
        self.terminal = true
        return ProcessFailed("scenario poll clock domain changed")
      }
  }
  let result = (self.poll_fn)(now)
  match result {
    ProcessReady(_) | ProcessFailed(_) => self.terminal = true
    ProcessWaiting(WaitUntil(target)) =>
      if target.domain() != now.domain() {
        self.terminal = true
        return ProcessFailed("scenario wait clock domain differs from poll")
      }
    ProcessWaiting(WaitForEvent(_)) => ()
  }
  result
}
