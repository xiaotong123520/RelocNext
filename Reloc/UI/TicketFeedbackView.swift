import SwiftUI

struct Ticket: Codable, Identifiable {
    var id = UUID()
    var category: String
    var title: String
    var detail: String
    var contact: String
    var createdAt = Date()
}

struct TicketFeedbackView: View {
    @AppStorage("tickets") private var ticketsData = Data()
    @State private var showingForm = false

    private var tickets: [Ticket] {
        (try? JSONDecoder().decode([Ticket].self, from: ticketsData)) ?? []
    }

    var body: some View {
        VStack {
                if tickets.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "envelope.open")
                            .font(.system(size: 56))
                            .foregroundStyle(.secondary)
                        Text("还没有提交过工单").font(.title3.bold())
                        Text("点右上角「+」提交你的第一条反馈；我们会在看到之后尽快回复。")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                        Button {
                            showingForm = true
                        } label: {
                            Label("提交反馈", systemImage: "plus")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding(24)
                } else {
                    List(tickets) { ticket in
                        NavigationLink {
                            TicketDetailView(ticket: ticket)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(ticket.title).font(.headline)
                                Text("\(ticket.category) · \(ticket.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(ticket.detail).font(.subheadline).lineLimit(3)
                            }
                        }
                    }
                }
            }
            .navigationTitle("工单反馈")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingForm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingForm) {
                TicketFormView { ticket in
                    var all = tickets
                    all.insert(ticket, at: 0)
                    ticketsData = (try? JSONEncoder().encode(all)) ?? Data()
                    Task {
                        var req = URLRequest(url: URL(string: "https://xn--1lqq7iexp1vp.com/dy/ticket")!)
                        req.httpMethod = "POST"
                        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                        req.httpBody = try? JSONEncoder().encode(ticket)
                        _ = try? await URLSession.shared.data(for: req)
                    }
                }
            }
    }
}

struct TicketFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var category = "问题反馈"
    @State private var title = ""
    @State private var detail = ""
    @State private var contact = ""
    let onSubmit: (Ticket) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("分类") {
                    Picker("分类", selection: $category) {
                        Text("问题反馈").tag("问题反馈")
                        Text("功能建议").tag("功能建议")
                        Text("其他").tag("其他")
                    }
                    .pickerStyle(.segmented)
                }
                Section("主题") {
                    TextField("简要说明遇到的问题或建议", text: $title)
                }
                Section("详细描述") {
                    TextEditor(text: $detail)
                        .frame(minHeight: 140)
                }
                Section("联系方式（可选）") {
                    TextField("QQ / Telegram / 邮箱 等，方便跟进", text: $contact)
                }
                Text("提交后会生成一个「工单号」，之后可以在「意见反馈」列表里继续跟进。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .navigationTitle("提交反馈")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("提交") {
                        onSubmit(Ticket(category: category, title: title, detail: detail, contact: contact))
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct TicketReply: Codable, Identifiable {
    var id: String { time + reply }
    var reply: String
    var time: String
    var who: String?
}

struct TicketDetailView: View {
    let ticket: Ticket
    @State private var replies: [TicketReply] = []
    @State private var loaded = false
    @State private var draft = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(ticket.title).font(.title3.bold())
                Text("\(ticket.category) · \(ticket.createdAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption).foregroundStyle(.secondary)
                Text(ticket.detail)
                if !ticket.contact.isEmpty {
                    Text("联系方式：\(ticket.contact)")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Divider()
                Text("作者回复").font(.headline)
                if replies.isEmpty {
                    Text(loaded ? "作者还没有回复。" : "加载中…")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(replies) { r in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.reply)
                            Text(r.time).font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.blue.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                HStack {
                    TextField("回复作者…", text: $draft)
                        .textFieldStyle(.roundedBorder)
                    Button("发送") {
                        Task {
                            var req = URLRequest(url: URL(string: "https://xn--1lqq7iexp1vp.com/dy/ticket/user-reply")!)
                            req.httpMethod = "POST"
                            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                            req.httpBody = try? JSONSerialization.data(withJSONObject: ["id": ticket.id.uuidString, "reply": draft])
                            _ = try? await URLSession.shared.data(for: req)
                            draft = ""
                            await loadReplies()
                        }
                    }
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("工单详情")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadReplies() }
        .refreshable { await loadReplies() }
    }

    private func loadReplies() async {
        struct Resp: Codable { struct DataBox: Codable { var replies: [TicketReply] }; var data: DataBox }
        var comps = URLComponents(string: "https://xn--1lqq7iexp1vp.com/dy/ticket/replies")!
        comps.queryItems = [URLQueryItem(name: "id", value: ticket.id.uuidString)]
        if let url = comps.url,
           let (data, _) = try? await URLSession.shared.data(from: url),
           let resp = try? JSONDecoder().decode(Resp.self, from: data) {
            replies = resp.data.replies
        }
        loaded = true
    }
}

// rebuild

// retry

// retry 0714
