%dw 2.0
import take from dw::core::Arrays
output application/json

// Scatter-Gather output is keyed by route index: "0" CRM, "1" orders, "2" support.
var profile = payload."0".payload
var ordersResult = payload."1".payload
var ticketsResult = payload."2".payload

fun isUnavailable(result) = (result.status default "") == "unavailable"

fun section(result, mapper) =
    if (isUnavailable(result)) result else mapper(result)

// Newest first. ISO dates (yyyy-MM-dd) sort correctly as strings.
fun newestFirst(items: Array) =
    if (isEmpty(items)) [] else (items orderBy $.orderDate)[-1 to 0]
---
{
    customerId: profile.customerId,
    profile: profile - "customerId",
    orders: section(ordersResult, (r) -> do {
        var orders = r.orders default []
        ---
        {
            count: sizeOf(orders),
            // sum() needs an array; on an empty list, selecting .total gives null.
            lifetimeValue: if (isEmpty(orders)) 0 else sum(orders map $.total),
            currency: r.currency,
            recent: newestFirst(orders) take 3
        }
    }),
    support: section(ticketsResult, (r) -> do {
        var open = (r.tickets default []) filter ($.status != "CLOSED")
        ---
        {
            openTickets: sizeOf(open),
            tickets: open map {
                id: $.id,
                subject: $.subject,
                priority: $.priority,
                status: $.status
            }
        }
    }),
    partial: isUnavailable(ordersResult) or isUnavailable(ticketsResult)
}
