import SwiftUI
import WidgetKit

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), items: [
            .init(name: "张三", service: "单色美甲", time: "10:00"),
            .init(name: "李四", service: "美睫", time: "14:00")
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let sharedDefaults = UserDefaults(suiteName: "group.org.example.paiban")
        let items = loadItems(from: sharedDefaults)
        let entry = SimpleEntry(date: Date(), items: items)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadItems(from defaults: UserDefaults?) -> [ScheduleItem] {
        guard let data = defaults?.data(forKey: "todaySchedule"),
              let items = try? JSONDecoder().decode([ScheduleItem].self, from: data) else {
            return []
        }
        return items
    }
}

struct ScheduleItem: Codable, Identifiable {
    var id: String { name + time }
    let name: String
    let service: String
    let time: String
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let items: [ScheduleItem]
}

struct paiban_widgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium, .systemLarge:
            mediumView
        @unknown default:
            smallView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "calendar")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(red: 0.356, green: 0.478, blue: 0.671))
                Text("今日排班")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Text(entry.date, style: .date)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            if entry.items.isEmpty {
                Spacer()
                Text("暂无预约")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer()
            } else {
                let item = entry.items[0]
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.time)
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(Color(red: 0.356, green: 0.478, blue: 0.671))
                    Text(item.name)
                        .font(.system(size: 15, weight: .bold))
                        .lineLimit(1)
                    Text(item.service)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                if entry.items.count > 1 {
                    Text("还剩 \(entry.items.count - 1) 单")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "calendar")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(red: 0.356, green: 0.478, blue: 0.671))
                Text("今日排班")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Text(entry.date, style: .date)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Text("·")
                    .foregroundStyle(.secondary)
                Text("\(entry.items.count) 单")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(red: 0.356, green: 0.478, blue: 0.671))
            }

            if entry.items.isEmpty {
                Spacer()
                Text("今日暂无预约")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer()
            } else {
                ForEach(entry.items.prefix(4)) { item in
                    HStack(spacing: 12) {
                        Text(item.time)
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .foregroundStyle(Color(red: 0.356, green: 0.478, blue: 0.671))
                            .frame(width: 48, alignment: .leading)
                        Text(item.name)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                        Text(item.service)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer()
                    }
                    if item.id != entry.items.prefix(4).last?.id {
                        Divider()
                    }
                }
                if entry.items.count > 4 {
                    Text("还有 \(entry.items.count - 4) 单...")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
    }
}

struct paiban_widget: Widget {
    let kind: String = "paiban_widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            paiban_widgetEntryView(entry: entry)
        }
        .configurationDisplayName("排班助手")
        .description("查看今日排班和预约信息")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

#if PAIBAN_ENABLE_PREVIEWS
#Preview(as: .systemSmall) {
    paiban_widget()
} timeline: {
    SimpleEntry(date: .now, items: [
        .init(name: "张三", service: "单色美甲", time: "10:00"),
        .init(name: "李四", service: "美睫", time: "14:00"),
        .init(name: "王五", service: "纹眉", time: "16:30")
    ])
    SimpleEntry(date: .now, items: [
        .init(name: "张三", service: "单色美甲", time: "10:00")
    ])
    SimpleEntry(date: .now, items: [])
}

#Preview(as: .systemMedium) {
    paiban_widget()
} timeline: {
    SimpleEntry(date: .now, items: [
        .init(name: "张三", service: "单色美甲", time: "10:00"),
        .init(name: "李四", service: "美睫", time: "14:00"),
        .init(name: "王五", service: "纹眉", time: "16:30"),
        .init(name: "赵六", service: "染发", time: "18:00"),
        .init(name: "孙七", service: "剪发", time: "19:30")
    ])
}
#endif
