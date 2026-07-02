# IsoProject

`afate/isoproject` is the headless engineering-project model for Isochronon.
It describes a local project as a device tree, applications, task
configuration, library/provider registry, and runtime profiles.

E1 intentionally stays offline/static: it does not scan devices, open native
interfaces, parse fieldbus packets, or replace MoonBit `moon.work` /
`moon.mod`. Later packages can turn this model into run plans and commissioning
reports.

```mbt check
///|
test "isoproject fixture is lint clean" {
  let project = iso_project_fixture()
  assert_true(project.lint().passes())
}
```
