// [FNC-UNLOCK] The fighters of the story (Champion Mode) can be picked from the start.
//
// Based on fnc_dlc_unlock.cpp of FNCReborn-TU2 by bjarnimaron (Apache-2.0, see NOTICE), which
// found the game's checks and how to ask its database. Unlike there, only fighters that are
// earned by playing are unlocked: those in the game's own table boxer_unlockable (BoxerID,
// FightIndex, Unlocked). What was sold comes from the player's own packages (Settings > DLC).
//
// Addresses are for default.xex v0.0.0.3 with title update 2.

#include <cstdint>
#include <cstring>
#include <map>
#include <mutex>

#include <rex/cvar.h>
#include <rex/logging.h>
#include <rex/ppc.h>

REXCVAR_DEFINE_BOOL(fnc_unlock_story, true, "Game",
                    "Let the fighters of the story be picked without beating them first");

extern "C" {
void __imp__sub_82D0F410(PPCContext& __restrict ctx, uint8_t* base);
void __imp__sub_82DA0C38(PPCContext& __restrict ctx, uint8_t* base);
void __imp__sub_82D98E08(PPCContext& __restrict ctx, uint8_t* base);
// The game's own steps of a database query.
void sub_82E80840(PPCContext& __restrict ctx, uint8_t* base);  // column(this, name)
void sub_82E80B08(PPCContext& __restrict ctx, uint8_t* base);  // column == value
void sub_82E80260(PPCContext& __restrict ctx, uint8_t* base);  // database(this, schema)
void sub_82E81A58(PPCContext& __restrict ctx, uint8_t* base);  // table(this, database, name)
void sub_82E7E350(PPCContext& __restrict ctx, uint8_t* base);  // where(table, condition, 1)
void sub_82E89640(PPCContext& __restrict ctx, uint8_t* base);  // result(this, query)
void sub_82438E68(PPCContext& __restrict ctx, uint8_t* base);  // release a handle
void sub_82E7D478(PPCContext& __restrict ctx, uint8_t* base);  // ~column
void sub_82E7DD28(PPCContext& __restrict ctx, uint8_t* base);  // rows(result)
void sub_82E895D8(PPCContext& __restrict ctx, uint8_t* base);  // ~result
}

namespace {

constexpr uint32_t kFieldLocked = 24;
constexpr uint32_t kSchema = 0x83061C44;
// Variables with the names of the table and its column.
constexpr uint32_t kTableName = 0x82FA5FE4;   // "boxer_unlockable"
constexpr uint32_t kColumnName = 0x82FA5FF8;  // "BoxerID"

uint32_t Load(const uint8_t* base, uint32_t address) {
  return __builtin_bswap32(*reinterpret_cast<const volatile uint32_t*>(base + address));
}

bool NamesAreThere(const uint8_t* base) {
  static const bool there = [base] {
    const auto is = [base](uint32_t variable, const char* name) {
      const uint32_t text = Load(base, variable);
      return text >= 0x82000000 && text < 0x83100000 &&
             !std::strcmp(reinterpret_cast<const char*>(base + text), name);
    };
    const bool found = is(kTableName, "boxer_unlockable") && is(kColumnName, "BoxerID");
    if (!found) {
      REXLOG_WARN("[FNC-UNLOCK] the table is not where it was expected: nothing is unlocked");
    }
    return found;
  }();
  return there;
}

// Is there a row for this fighter in boxer_unlockable?
bool AskDatabase(PPCContext& ctx, uint8_t* base, uint32_t boxer) {
  constexpr uint32_t kStack = 256;
  const uint32_t stack_before = ctx.r1.u32;
  const uint32_t stack = stack_before - kStack;
  *reinterpret_cast<uint32_t*>(base + stack) = __builtin_bswap32(stack_before);
  ctx.r1.u64 = stack;
  const uint32_t table = stack + 80, database = stack + 84, column = stack + 96,
                 result = stack + 160;

  ctx.r3.u64 = column;
  ctx.r4.u64 = Load(base, kColumnName);
  sub_82E80840(ctx, base);
  ctx.r4.u64 = boxer;
  sub_82E80B08(ctx, base);
  const uint32_t condition = ctx.r3.u32;
  ctx.r3.u64 = database;
  ctx.r4.u64 = Load(base, kSchema);
  sub_82E80260(ctx, base);
  ctx.r4.u64 = ctx.r3.u64;
  ctx.r3.u64 = table;
  ctx.r5.u64 = Load(base, kTableName);
  sub_82E81A58(ctx, base);
  ctx.r4.u64 = condition;
  ctx.r5.u64 = 1;
  sub_82E7E350(ctx, base);
  ctx.r4.u64 = ctx.r3.u64;
  ctx.r3.u64 = result;
  sub_82E89640(ctx, base);
  ctx.r3.u64 = table;
  sub_82438E68(ctx, base);
  ctx.r3.u64 = database;
  sub_82438E68(ctx, base);
  ctx.r3.u64 = column;
  sub_82E7D478(ctx, base);
  ctx.r3.u64 = result;
  sub_82E7DD28(ctx, base);
  const bool found = (ctx.r3.u32 & 0xFFFF) != 0;
  ctx.r3.u64 = result;
  sub_82E895D8(ctx, base);

  ctx.r1.u64 = stack_before;
  return found;
}

// Asked for fighters the game calls locked. Asks the database once for each.
bool IsStoryFighter(PPCContext& ctx, uint8_t* base, uint32_t boxer) {
  if (!REXCVAR_GET(fnc_unlock_story) || !NamesAreThere(base)) {
    return false;
  }
  static std::mutex mutex;
  static std::map<uint32_t, bool> known;
  {
    std::lock_guard<std::mutex> lock(mutex);
    if (const auto it = known.find(boxer); it != known.end()) {
      return it->second;
    }
  }
  const bool story = AskDatabase(ctx, base, boxer);
  std::lock_guard<std::mutex> lock(mutex);
  if (known.emplace(boxer, story).second) {
    REXLOG_INFO("[FNC-UNLOCK] fighter {} {}", boxer,
                story ? "is from the story: unlocked" : "is not from the story: stays locked");
  }
  return story;
}

}  // namespace

// A field of a fighter's database row, for lists such as the Boxer Gallery.
extern "C" void sub_82D0F410(PPCContext& __restrict ctx, uint8_t* base) {
  const uint32_t field = ctx.r3.u32, boxer = ctx.r4.u32;
  __imp__sub_82D0F410(ctx, base);
  if (field == kFieldLocked && ctx.r3.u32 == 1) {
    ctx.r3.u64 = IsStoryFighter(ctx, base, boxer) ? 0 : 1;
  }
}

// Is this fighter unlocked? Asked by the choice of fighters in Fight Now.
extern "C" void sub_82DA0C38(PPCContext& __restrict ctx, uint8_t* base) {
  const uint32_t boxer = ctx.r3.u32;
  __imp__sub_82DA0C38(ctx, base);
  if ((ctx.r3.u32 & 0xFF) == 0) {
    ctx.r3.u64 = IsStoryFighter(ctx, base, boxer) ? 1 : 0;
  }
}

// Is this venue unlocked? Only noted: the only locked ones known are those of the Legends Pack.
extern "C" void sub_82D98E08(PPCContext& __restrict ctx, uint8_t* base) {
  const uint32_t venue = ctx.r3.u32;
  __imp__sub_82D98E08(ctx, base);
  if ((ctx.r3.u32 & 0xFF) == 0) {
    static std::mutex mutex;
    static std::map<uint32_t, bool> noted;
    std::lock_guard<std::mutex> lock(mutex);
    if (noted.emplace(venue, true).second) {
      REXLOG_INFO("[FNC-UNLOCK] venue {} is locked", venue);
    }
  }
}
