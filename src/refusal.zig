//! Whether a System One server refused a request for its size. It is the one refusal a `--infer`
//! run carries on past: a batch the server would not take goes again with half the questions, while
//! every other unit is still answered.
const std = @import("std");
const assert = @import("assert.zig");
const facts = @import("facts.zig");
const tai = @import("tai");

/// Whether the server refused `which`, a unit of the --infer run, for its size: HTTP 413, Jev's
/// max_tokens_exceeded, or a System One server naming an "N-token limit" a request went past. Both
/// halves of the wording are wanted: a 400 that mentions "api-token" says nothing about size, and
/// a unit split or skipped on it would be lost silently. A unit refused even as a single question
/// cannot fit a smaller batch, so its questions go unasked and the rest of the run carries on.
/// `err` and `d` are what the request that went out returned.
pub fn unit(which: *const facts.Unit, err: anyerror, d: tai.Client.Diagnostics) bool {
    if (d.attempts == 0) assert.panic("{s}: asking whether '{s}' was too large to send, though no request of it was made; call unit() after the request went out, so that Diagnostics says what the server answered", .{ which.path, which.name });
    if (d.status == .payload_too_large) return true;
    const named = std.mem.indexOf(u8, d.body, "-token") != null and std.mem.indexOf(u8, d.body, "limit") != null;
    const refused = err == error.BadRequest and (std.mem.indexOf(u8, d.body, "max_tokens_exceeded") != null or named);
    if (refused and d.status != .bad_request) assert.panic("{s}: '{s}' was refused as too large with HTTP {d}, not 400; tai reports BadRequest only for 400", .{ which.path, which.name, if (d.status) |s| @backingInt(s) else 0 });
    return refused;
}
