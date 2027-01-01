import SwiftUI

// Aus dem Paket PencilSpiegel22 (MeanduneAssets/PencilShadowModul),
// für Meandune angepasst (0.0.0.43): Das Einstellungspanel des Pakets
// als Inhalt des improvisierten Mini-Fensters (Extras-Button, zweiter
// Tap). Die Hintergrund-Sektion des Pakets (Original/Weiß/Foto) entfällt,
// weil das Spiegelbild in Meandune transparent über der App liegt;
// alle anderen Sektionen und Regler bleiben unverändert.

/// Die Einstellungen des Pencil-Spiegels, als Fensterinhalt.
struct PencilShadowSettingsView: View {
    @ObservedObject private var options = MirrorOptions.shared
    @ObservedObject private var meter = FrameMeter.shared

    var body: some View {
        ScrollView(showsIndicators: false) {
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            section("Bewegung") {
                percent("Glättung", $options.settings.smoothing)
                note("Null folgt dem Stift ohne Verzögerung. Zittert das Spiegelbild, schieb höher.")
            }
            section("Modell") {
                Picker("Farbe des Modells", selection: $options.settings.modelIsWhite) {
                    Text("Weiß").tag(true)
                    Text("Schwarz").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                note("Schwarz kehrt alle Texturen um.")
                Toggle("Flache Seite zeigen", isOn: $options.settings.showsFlatSide)
                Toggle("Drehung beachten", isOn: $options.settings.countsRotation)
                    .disabled(!options.settings.showsFlatSide)
                    .opacity(options.settings.showsFlatSide ? 1 : 0.4)
                note(options.settings.showsFlatSide
                     ? "Aus: Die flache Seite bleibt immer oben, auch wenn man den Stift dreht."
                     : "Ohne flache Seite ist der Stift überall rund. Die Drehung spielt dann keine Rolle.")
            }
            section("Überblendung") {
                percent("Transparenz", $options.settings.transparency)
                percent("Farbig", $options.settings.tint)
                Picker("Farbe der Überblendung", selection: $options.settings.tintIsWhite) {
                    Text("Schwarz").tag(false)
                    Text("Weiß").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                note("Die Farbe gilt nur für die Überblendung, nicht für das Modell.")
            }
            section("Stift") {
                Toggle("Schatten bei geradem Stift ausblenden", isOn: $options.settings.hidesStraightShadow)
                note("Wird der Stift fast gerade gehalten, verschwindet der Schatten, wie beim Ende des Hoverns. Die Messwerte werden dann ignoriert. Das Spiegelbild gleitet langsam in die Senkrechte.")
            }
            section("Nebel") {
                Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 14) {
                    GridRow {
                        Text("")
                        Text("Hover aus max. Höhe")
                            .font(AppTypography.font(size: 15, emphasized: true))
                        Text("Berühren / letzte Höhe")
                            .font(AppTypography.font(size: 15, emphasized: true))
                    }
                    GridRow {
                        Text("Beginn")
                        fogCell($options.settings.fogStart, 0...175, "\(whole(options.settings.fogStart)) mm")
                        fogCell($options.settings.fogTouchStart, 0...175, "\(whole(options.settings.fogTouchStart)) mm")
                    }
                    GridRow {
                        Text("Ende")
                        fogCell($options.settings.fogEnd, 5...250, "\(whole(options.settings.fogEnd)) mm")
                        fogCell($options.settings.fogTouchEnd, 5...250, "\(whole(options.settings.fogTouchEnd)) mm")
                    }
                }
                note("Tiefe hinter dem Glas. Zwischen maximaler Höhe und dem Glas wird gleichmäßig überblendet.")
            }
            footer
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Bausteine

    private var footer: some View {
        HStack(alignment: .firstTextBaseline) {
            Button("Zurücksetzen") { options.settings = MirrorSettings() }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("Version 22")
                    .font(AppTypography.font(size: 13, emphasized: true))
                FrameRate(meter: meter)
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(AppTypography.font(size: 17, emphasized: true))
            content()
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(AppTypography.font(size: 13))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func whole(_ value: Double) -> Int {
        Int(value.rounded())
    }

    private func percent(_ title: String, _ value: Binding<Double>) -> some View {
        slider(title, value, 0...1, "\(whole(value.wrappedValue * 100)) %")
    }

    /// Eine Zelle der Nebel-Tabelle: Wert oben, Regler darunter.
    private func fogCell(_ value: Binding<Double>, _ range: ClosedRange<Double>, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Slider(value: value, in: range)
        }
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(label)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
                .accessibilityLabel(title)
        }
    }
}

/// Für sich allein, damit nicht jede Sekunde das ganze Einstellungsfeld neu entsteht.
private struct FrameRate: View {
    @ObservedObject var meter: FrameMeter

    var body: some View {
        Text(meter.rate.map { "\($0) Bilder/s" } ?? " ")
            .font(AppTypography.font(size: 13))
            .monospacedDigit()
            .foregroundStyle(.secondary)
    }
}
