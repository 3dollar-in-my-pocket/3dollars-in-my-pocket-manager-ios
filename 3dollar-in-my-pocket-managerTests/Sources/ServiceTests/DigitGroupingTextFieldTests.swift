import UIKit
import XCTest

@testable import _dollar_in_my_pocket_manager

final class DigitGroupingTextFieldTests: XCTestCase {
    func test_TH1678_TC24_숫자를입력하면_하이픈이붙고값변경이벤트가간다() {
        let field = makeContactField(text: "010-1234-567")
        var changedTexts: [String] = []
        let recorder = EditingChangedRecorder { changedTexts.append($0) }
        field.textField.addTarget(recorder, action: #selector(EditingChangedRecorder.record(_:)), for: .editingChanged)

        let shouldChange = type(field, replacing: NSRange(location: 12, length: 0), with: "8")

        XCTAssertFalse(shouldChange)
        XCTAssertEqual(field.textField.text, "010-1234-5678")
        XCTAssertEqual(changedTexts, ["010-1234-5678"])
    }

    func test_TH1678_TC24_붙여넣으면_숫자만남겨다시나눈다() {
        let field = makeContactField(text: "")

        _ = type(field, replacing: NSRange(location: 0, length: 0), with: "010 9876 5432")

        XCTAssertEqual(field.textField.text, "010-9876-5432")
    }

    func test_TH1678_TC24_하이픈바로뒤에서지우면_앞숫자가지워진다() {
        let field = makeContactField(text: "010-1234-5678")

        _ = type(field, replacing: NSRange(location: 3, length: 1), with: "")

        XCTAssertEqual(field.textField.text, "011-234-5678")
    }

    func test_TH1678_TC24_커서는입력한숫자바로뒤에놓인다() {
        XCTAssertEqual(DigitGroupingEdit.offset(afterDigitCount: 3, in: "010-1234-5678"), 3)
        XCTAssertEqual(DigitGroupingEdit.offset(afterDigitCount: 4, in: "010-1234-5678"), 5)
        XCTAssertEqual(DigitGroupingEdit.offset(afterDigitCount: 11, in: "010-1234-5678"), 13)
        XCTAssertEqual(DigitGroupingEdit.offset(afterDigitCount: 0, in: "010-1234-5678"), 0)
    }

    func test_TH1678_TC24_TC26_가게정보수정화면_연락처는숫자키패드_SNS는URL키보드에자동대문자교정이꺼져있다() {
        let view = EditStoreInfoView()

        XCTAssertEqual(view.contactNumberField.textField.textField.keyboardType, .numberPad)
        XCTAssertEqual(view.snsField.textField.textField.keyboardType, .URL)
        XCTAssertEqual(view.snsField.textField.textField.autocapitalizationType, UITextAutocapitalizationType.none)
        XCTAssertEqual(view.snsField.textField.textField.autocorrectionType, .no)
    }

    private func makeContactField(text: String) -> TextField {
        let field = TextField()
        field.digitGroupingFormatter = ContactNumberFormatter.format
        field.textField.text = text
        return field
    }

    private func type(_ field: TextField, replacing range: NSRange, with string: String) -> Bool {
        let delegate = field.textField.delegate
        return delegate?.textField?(field.textField, shouldChangeCharactersIn: range, replacementString: string) ?? true
    }
}

private final class EditingChangedRecorder: NSObject {
    private let onChange: (String) -> Void

    init(onChange: @escaping (String) -> Void) {
        self.onChange = onChange
    }

    @objc func record(_ textField: UITextField) {
        onChange(textField.text ?? "")
    }
}
