# frozen_string_literal: true

require 'rails_helper'
require "#{BenefitSponsors::Engine.root}/spec/shared_contexts/benefit_market.rb"
require "#{BenefitSponsors::Engine.root}/spec/shared_contexts/benefit_application.rb"

# Every example here runs against real records: no stubs, no doubles, no authorize bypass.
RSpec.describe Employers::CensusEmployeesController, type: :controller, dbclean: :after_each do
  include_context "setup benefit market with market catalogs and product packages"
  include_context "setup initial benefit application"

  let(:employer_profile) { abc_profile }

  let!(:other_organization) do
    FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_aca_shop_cca_employer_profile, site: site)
  end
  let(:other_employer_profile) { other_organization.employer_profile }
  let!(:other_benefit_sponsorship) do
    sponsorship = other_employer_profile.add_benefit_sponsorship
    sponsorship.aasm_state = :active
    sponsorship.save
    sponsorship
  end

  let!(:own_employee) do
    FactoryBot.create(:benefit_sponsors_census_employee,
                      employer_profile: employer_profile,
                      benefit_sponsorship: benefit_sponsorship)
  end

  let!(:other_employee) do
    FactoryBot.create(:benefit_sponsors_census_employee,
                      employer_profile: other_employer_profile,
                      benefit_sponsorship: other_benefit_sponsorship)
  end

  let(:staff_person) { FactoryBot.create(:person) }
  let(:staff_user) { FactoryBot.create(:user, person: staff_person) }

  let(:roster_path) { controller.benefit_sponsors.profiles_employers_employer_profile_path(employer_profile, tab: 'employees') }
  let(:not_found_message) { "The employee could not be found on this employer's roster." }

  before do
    staff_person.employer_staff_roles << EmployerStaffRole.new(person: staff_person,
                                                               is_owner: true,
                                                               benefit_sponsor_employer_profile_id: employer_profile.id)
    staff_person.save!
    sign_in staff_user
  end

  def other_employee_snapshot
    CensusEmployee.find(other_employee.id).attributes
  end

  shared_examples 'refuses an employee from another employer' do
    it 'redirects to the roster with an error and leaves the employee untouched' do
      expect { perform_request(other_employee.id) }.not_to(change { other_employee_snapshot })

      expect(response).to redirect_to(roster_path)
      expect(flash[:error]).to eq(not_found_message)
    end

    it 'answers an id that does not exist the same way' do
      perform_request(BSON::ObjectId.new)

      expect(response).to redirect_to(roster_path)
      expect(flash[:error]).to eq(not_found_message)
    end
  end

  describe 'GET show' do
    def perform_request(id)
      get :show, params: { employer_profile_id: employer_profile.id, id: id }
    end

    it_behaves_like 'refuses an employee from another employer'

    it "still shows the employer's own employee" do
      perform_request(own_employee.id)

      expect(response).to have_http_status(:success)
      expect(response).to render_template('show')
    end
  end

  describe 'GET edit' do
    def perform_request(id)
      get :edit, params: { employer_profile_id: employer_profile.id, id: id }
    end

    it_behaves_like 'refuses an employee from another employer'

    it "still edits the employer's own employee" do
      perform_request(own_employee.id)

      expect(response).to have_http_status(:success)
      expect(response).to render_template('edit')
    end
  end

  describe 'PUT update' do
    def perform_request(id)
      put :update, params: { employer_profile_id: employer_profile.id, id: id, census_employee: { first_name: 'Changed' } }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET delink' do
    def perform_request(id)
      get :delink, params: { employer_profile_id: employer_profile.id, census_employee_id: id }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET terminate' do
    def perform_request(id)
      get :terminate, params: { employer_profile_id: employer_profile.id, census_employee_id: id, termination_date: TimeKeeper.date_of_record.to_s }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET rehire' do
    def perform_request(id)
      get :rehire, params: { employer_profile_id: employer_profile.id, census_employee_id: id, rehiring_date: TimeKeeper.date_of_record.to_s }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET cobra' do
    def perform_request(id)
      get :cobra, params: { employer_profile_id: employer_profile.id, census_employee_id: id, cobra_date: TimeKeeper.date_of_record.to_s }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET cobra_reinstate' do
    def perform_request(id)
      get :cobra_reinstate, params: { employer_profile_id: employer_profile.id, census_employee_id: id }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET confirm_effective_date' do
    def perform_request(id)
      get :confirm_effective_date, params: { employer_profile_id: employer_profile.id, census_employee_id: id, type: 'cobra' }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'GET benefit_group' do
    def perform_request(id)
      get :benefit_group, params: { employer_profile_id: employer_profile.id, id: id }
    end

    it_behaves_like 'refuses an employee from another employer'
  end

  describe 'a user with no access to the employer in the URL' do
    let(:outsider_person) { FactoryBot.create(:person) }
    let(:outsider_user) { FactoryBot.create(:user, person: outsider_person) }
    let(:access_denied_message) { 'Access not allowed for benefit_sponsors/employer_profile_policy.show?, (Pundit policy)' }

    before { sign_in outsider_user }

    it "gets the same refusal whether or not the employee belongs to that employer" do
      [own_employee.id, other_employee.id, BSON::ObjectId.new].each do |id|
        get :show, params: { employer_profile_id: employer_profile.id, id: id }

        expect(response).to redirect_to(root_path)
        expect(flash[:error]).to eq(access_denied_message)
      end
    end
  end

  describe 'a script request for an employee from another employer' do
    it 'returns 404 with no body and leaves the employee untouched' do
      expect do
        get :terminate, params: { employer_profile_id: employer_profile.id, census_employee_id: other_employee.id,
                                  termination_date: TimeKeeper.date_of_record.to_s }, xhr: true, format: :js
      end.not_to(change { other_employee_snapshot })

      expect(response).to have_http_status(:not_found)
      expect(response.body).to be_blank
    end
  end

  describe 'POST change_expected_selection' do
    it "does not change an employee of another employer" do
      expect do
        post :change_expected_selection, params: { employer_profile_id: employer_profile.id, ids: [other_employee.id.to_s], expected_selection: 'WAIVE' }
      end.not_to(change { other_employee_snapshot })

      expect(response.parsed_body['status']).to eq(500)
    end

    it "does not change the employer's own employee when another employer's id is mixed in" do
      expect do
        post :change_expected_selection, params: { employer_profile_id: employer_profile.id,
                                                   ids: [own_employee.id.to_s, other_employee.id.to_s],
                                                   expected_selection: 'WAIVE' }
      end.not_to(change { CensusEmployee.find(own_employee.id).expected_selection })
    end

    it "still changes the employer's own employee" do
      post :change_expected_selection, params: { employer_profile_id: employer_profile.id, ids: [own_employee.id.to_s], expected_selection: 'WAIVE' }

      expect(response.parsed_body['status']).to eq(200)
      expect(CensusEmployee.find(own_employee.id).expected_selection).to eq('waive')
    end
  end
end
