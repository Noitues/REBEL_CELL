/* Loads campaign_auto.html's script into a node vm context (no browser). Page path: env HTML, else the page next to this folder.
   require("./load.js") returns the context: X.CL (campaign levers), X.AM (raid engine), X.TK (fight engine), X.CMA_BOT, X.DEV, ... */
const fs = require("fs"), vm = require("vm"), path = require("path");
const F = process.env.HTML || path.resolve(__dirname, "..", "campaign_auto.html");
const html = fs.readFileSync(F, "utf8");
const code = html.match(/<script>([\s\S]*)<\/script>/)[1];
const ctx = { structuredClone, console, Math, setTimeout };
vm.createContext(ctx);
const names = ("openingRows openingCheck streetCfg g1NetCfg g1NetApply g1FightList remP hag hagOff cardP impP upgPriceOf transformP impUpPrice rerollPrice runMaxHp siteRaidTarget siteRaidRoute siteRosterOf siteRaidOn smallEvacEnd stnActive evacWhy evacMove stationMove advMoves recallRosterOf " +
  "CMA_BOT AM TK TKB CL CMA newCampaign doMove legal apiState stn stOf raidForecast rosterOf routeFor beginRaid maybeRaid noRun reachInfo siteOf claimedIds pinOf nbrIds thrList nextThr " +
  "heatAdd makeRaid raidCfg claimSite stationWhy CL0 deploy aftermath afterDone traceRoad restPrice doMove0 stnState BUILD_ID addOp toCity nextFloor streetDeath streetOver clearHeat " +
  "raidCrew occupants siteState runOp OPK loseRunner FCS DEV lockerOf lockTx wsLv CELLDOC CELL_BENCH cellOn cellStep cellMove cellWhy cellSync cellRefresh cellFx cellAfterNetrun cellAfterRaid cellLeak cellNew cellIds cellRollOffer cellRepairPreview isBenched activeCrew impP incomingText docOn ghostOn ghostGo ghostStart runImps supplyOffer hqPay wsC shopHqC impPrice2 impCar S2DOC wsSlotCost wsOrderCost eliteHeat deathHeat rosterCap activeMax moveFree stnFallback giveImp c4Carrier C4H c4Has c4Ln c4Carried RAID_MIX RAID_MIX_C5 mixApply mixTier raidSeed").split(" ");
vm.runInContext(code + "\n;" + names.map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";") +
  ";this.getCUR=()=>CUR;this.setCUR=c=>{CUR=c};", ctx);
ctx.PAGE = F;
module.exports = ctx;
