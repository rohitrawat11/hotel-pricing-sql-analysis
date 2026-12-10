// Power Query (M): Home > Get data > Blank query > Advanced Editor, paste, name the query "hotels".
let
    Source = Csv.Document(
        Web.Contents("https://raw.githubusercontent.com/rohitrawat11/hotel-pricing-sql-analysis/main/data/hotels.csv"),
        [Delimiter = ",", Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"is_canceled", Int64.Type}, {"lead_time", Int64.Type}, {"arrival_date_year", Int64.Type},
        {"stays_in_weekend_nights", Int64.Type}, {"stays_in_week_nights", Int64.Type},
        {"adults", Int64.Type}, {"babies", Int64.Type}, {"is_repeated_guest", Int64.Type}}),
    Children = Table.TransformColumns(Typed, {{"children", each try Number.From(_) otherwise 0, type number}}),
    Adr = Table.TransformColumns(Children, {{"adr", each Number.From(_, "en-US"), type number}}),
    Nights = Table.AddColumn(Adr, "Total Nights", each [stays_in_weekend_nights] + [stays_in_week_nights], Int64.Type),
    Clean = Table.SelectRows(Nights, each [adults] + [children] + [babies] > 0
        and [Total Nights] > 0 and [adr] > 0 and [adr] <= 1000),
    MonthNum = Table.AddColumn(Clean, "Month Num", each List.PositionOf(
        {"January","February","March","April","May","June","July","August","September","October","November","December"},
        [arrival_date_month]) + 1, Int64.Type),
    Band = Table.AddColumn(MonthNum, "Lead Time Band", each
        if [lead_time] <= 7 then "0-7 days"
        else if [lead_time] <= 30 then "8-30 days"
        else if [lead_time] <= 90 then "31-90 days"
        else if [lead_time] <= 180 then "91-180 days"
        else "180+ days", type text),
    BandOrder = Table.AddColumn(Band, "Lead Band Order", each
        if [lead_time] <= 7 then 1 else if [lead_time] <= 30 then 2 else if [lead_time] <= 90 then 3
        else if [lead_time] <= 180 then 4 else 5, Int64.Type),
    Keep = Table.SelectColumns(BandOrder, {"hotel", "is_canceled", "lead_time", "Lead Time Band", "Lead Band Order",
        "arrival_date_year", "arrival_date_month", "Month Num", "Total Nights", "market_segment",
        "deposit_type", "is_repeated_guest", "adr"})
in
    Keep
