# Contributing to InfraReadyPortfolio

We welcome contributions to the InfraReadyPortfolio! Whether you're fixing bugs, improving documentation, or adding new tools, your help is greatly appreciated. To ensure a smooth and effective collaboration, please follow these guidelines.

## How to Contribute

1.  **Fork the Repository**: Start by forking the `InfraReadyPortfolio` repository to your GitHub account.
2.  **Clone Your Fork**: Clone your forked repository to your local machine:
    ```bash
    git clone https://github.com/nikhilsalunkemumbai/InfraReadyPortfolio.git
    cd InfraReadyPortfolio
    ```
3.  **Create a New Branch**: Create a new branch for your feature or bug fix:
    ```bash
    git checkout -b feature/your-feature-name
    # or
    git checkout -b bugfix/your-bug-fix-name
    ```
4.  **Make Your Changes**:
    *   Ensure your code adheres to the existing coding style and conventions of the project.
    *   For new tools, follow the established directory structure (`<Category_ID>_<Category_Name>/<Tool_ID>_<Tool_Name>/`).
    *   Include comprehensive unit and, where applicable, integration tests for your changes.
    *   Update relevant `README.md` files with usage instructions and examples.
    *   Ensure `tool_manifest.yaml` is correctly populated for any new tools.
5.  **Run Tests**: Before committing, run all tests to ensure your changes haven't introduced any regressions:
    ```bash
    # (Specific test command will be provided later, or refer to individual tool READMEs)
    ```
6.  **Commit Your Changes**: Write clear, concise commit messages. Follow the [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) specification, if possible.
    ```bash
    git commit -m "feat(category): Add new amazing tool"
    # or
    git commit -m "fix(tool): Resolve bug in x-feature"
    ```
7.  **Push to Your Fork**:
    ```bash
    git push origin feature/your-feature-name
    ```
8.  **Create a Pull Request (PR)**:
    *   Go to the original `InfraReadyPortfolio` repository on GitHub.
    *   You should see a prompt to create a new Pull Request from your recently pushed branch.
    *   Provide a clear title and detailed description of your changes in the PR.
    *   Reference any related issues.

## Code of Conduct

Please note that this project is released with a Contributor Code of Conduct. By participating in this project, you agree to abide by its terms.

## Questions?

If you have any questions or need clarification, please open an issue in the repository.
