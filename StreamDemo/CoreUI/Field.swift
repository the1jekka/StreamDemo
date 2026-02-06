import SwiftUI

struct Field<Label: View, Content: View>: View {
    private let label: Label
    private let content: Content
    
    init(label: Label, content: Content) {
        self.label = label
        self.content = content
    }
    
    init(@ViewBuilder label: () -> Label, @ViewBuilder content: () -> Content) {
        self.label = label()
        self.content = content()
    }
    
    var body: some View {
        LabeledContent {
            content
        } label: {
            label
        }
    }
}

extension Field where Label == Text, Content == TextField<Text> {
    static func formInputField(label: String, placeholder: String, text: Binding<String>) -> Self {
        Field {
            Text(label)
        } content: {
            TextField(placeholder, text: text)
        }

    }
}

#Preview {
    Field {
        Text("Preview")
            .font(.body)
    } content: {
        TextField("Input", text: .constant(""))
            .font(.body)
    }
}
