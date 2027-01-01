import amber
import gleam/order
import gleam/time/duration
import gleeunit/should

pub fn os_uptime_test() {
  let assert Ok(uptime) = amber.os_uptime()
  should.equal(duration.compare(uptime, duration.seconds(0)), order.Gt)
}
