//
//  PersonalInfoViewController.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 13/10/26.
//

import UIKit

class PersonalInfoViewController: UIViewController {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var avatarImageView: UIImageView!
    @IBOutlet weak var photoButton: UIButton!
    @IBOutlet weak var nameTextField: UITextField!
    @IBOutlet weak var lastNameTextField: UITextField!
    @IBOutlet weak var trainerNameTextField: UITextField!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var saveButton: UIButton!

    private let presenter: PersonalInfoPresenter

    init(presenter: PersonalInfoPresenter) {
        self.presenter = presenter
        super.init(nibName: "PersonalInfoViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
        presenter.viewDidLoad()
    }

    private func setupView() {
        //La foto de perfil queda fuera de esta entrega: se muestra un avatar genérico
        photoButton.isHidden = true
        avatarImageView.image = UIImage(systemName: "person.crop.circle.fill")
        avatarImageView.tintColor = UIColor(named: "marketAccent")

        //El correo viene de Firebase Auth y no se edita aquí
        emailTextField.isEnabled = false
        emailTextField.textColor = UIColor(named: "marketMuted")

        nameTextField.autocapitalizationType = .words
        lastNameTextField.autocapitalizationType = .words
        trainerNameTextField.placeholder = "Ej. ash_kanto"
        [nameTextField, lastNameTextField, trainerNameTextField].forEach { $0?.delegate = self }
    }

    @IBAction func saveProfile(_ sender: UIButton) {
        view.endEditing(true)
        presenter.didTapSave(name: nameTextField.text ?? "",
                             lastName: lastNameTextField.text ?? "",
                             trainerName: trainerNameTextField.text ?? "")
    }
}

extension PersonalInfoViewController: PersonalInfoView {
    func manageLoader(_ isLoading: Bool) {
        isLoading ? showLoader() : hideLoader()
    }

    func showErrorMessage(_ message: String) {
        showErrorAlert(message: message)
    }

    func showTexts(title: String, subtitle: String, button: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        saveButton.setTitle(button, for: .normal)
    }

    func showProfile(name: String, lastName: String, trainerName: String, email: String) {
        nameTextField.text = name
        lastNameTextField.text = lastName
        trainerNameTextField.text = trainerName
        emailTextField.text = email
    }

    func showSaved(message: String) {
        showAlert(title: "Perfil guardado", message: message) { [weak self] in
            self?.presenter.didConfirmSaved()
        }
    }
}

extension PersonalInfoViewController: UITextFieldDelegate {
    //Al presionar "return" pasa al siguiente campo o cierra el teclado
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        switch textField {
        case nameTextField:
            lastNameTextField.becomeFirstResponder()
        case lastNameTextField:
            trainerNameTextField.becomeFirstResponder()
        default:
            textField.resignFirstResponder()
        }
        return true
    }
}
