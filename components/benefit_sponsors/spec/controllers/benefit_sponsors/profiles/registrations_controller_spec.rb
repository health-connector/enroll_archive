require 'rails_helper'

module BenefitSponsors
  RSpec.describe Profiles::RegistrationsController, type: :controller, dbclean: :after_each do

    routes { BenefitSponsors::Engine.routes }
    let!(:security_question)  { FactoryBot.create_default :security_question }
    let!(:rating_area) { create_default(:benefit_markets_locations_rating_area) }
    let(:agency_class) { BenefitSponsors::Organizations::OrganizationForms::RegistrationForm }
    # let!(:site)  { FactoryBot.create(:benefit_sponsors_site, :with_owner_exempt_organization, :dc, :with_benefit_market) }
    let!(:site) { create(:benefit_sponsors_site, :with_benefit_market, :as_hbx_profile, :dc) }
    let(:person) { FactoryBot.create(:person) }
    let(:edit_user) { FactoryBot.create(:user, :person => person)}
    let(:user) { FactoryBot.create(:user) }
    let(:update_user) { edit_user }
    let(:benefit_sponsor_user) { user }
    let(:broker_agency_user) { nil }

    let(:phone_attributes) do
      {
        :kind => "work",
        :number => "8768776",
        :area_code => "876",
        :extension => "extension"
      }
    end

    let(:address_attributes) do
      {
        :kind => "primary",
        :address_1 => "address 1",
        :address_2 => "address 2",
        :city => "city",
        :state => "MA",
        :zip => "01026",
        :county => 'Berkshire'
      }
    end

    let(:office_locations_attributes) do
      {
        0 => {
          :is_primary => true,
          :address_attributes => address_attributes,
          :phone_attributes => phone_attributes
        }
      }
    end

    let(:employer_profile_attributes) do
      {
        :office_locations_attributes => office_locations_attributes,
        :contact_method => :paper_and_electronic
      }
    end

    let(:broker_profile_attributes) do
      { :ach_account_number => "1234567890",
        :ach_routing_number => "011000015",
        :ach_routing_number_confirmation => "011000015",
        :market_kind => :shop,
        :office_locations_attributes => office_locations_attributes,
        :contact_method => :paper_and_electronic}
    end

    let(:benefit_sponsor_organization) do
      {
        :entity_kind => :tax_exempt_organization,
        :legal_name => "uweyrtuo",
        :dba => "uweyruoy",
        :fein => "237864678",
        :profile_attributes => employer_profile_attributes
      }
    end

    let(:broker_organization) do
      {
        :entity_kind => :s_corporation,
        :legal_name => "uweyrtuo",
        :dba => "uweyruoy",
        :fein => "237864678",
        :profile_attributes => broker_profile_attributes
      }
    end

    let(:staff_roles_attributes) do
      { 0 =>
        {
          :first_name => "weuryit",
          :last_name => "uyiwetr",
          :dob => "11/11/1990",
          :email => "t@t.com",
          :area_code => "786",
          :number => "8768766",
          :extension => "",
          :npn => "234234123"
        }}
    end

    before :each do
      allow(Settings.site).to receive(:key).and_return(:dc)
      allow(controller).to receive(:set_ie_flash_by_announcement).and_return true
    end

    shared_examples_for "initialize registration form" do |action, params, profile_type|
      before do
        user = send("#{profile_type}_user")
        sign_in user if user
        if params[:id].present?
          sign_in edit_user
          params[:id] = send(profile_type).profiles.first.id.to_s
        end

        params[:agency] = send("#{profile_type}_params") if params.empty?
        get action, params: params
      end
      it "should initialize agency" do
        expect(assigns(:agency).class).to eq agency_class
      end

      it "should have #{profile_type} as profile type on form" do
        expect(assigns(:agency).profile_type).to eq(params[:profile_type] || profile_type)
      end
    end

    describe "GET new", dbclean: :after_each do

      shared_examples_for "initialize profile for new" do |profile_type|

        before do
          user = send("#{profile_type}_user")
          sign_in user if user
          get :new, params: { profile_type: profile_type }
        end

        context 'valid request' do
          it "should render new template" do
            expect(response).to render_template("new")
          end

          it "should return http success" do
            expect(response).to have_http_status(:success)
          end
        end


      end

      it_behaves_like "initialize profile for new", "benefit_sponsor"
      it_behaves_like "initialize profile for new", "broker_agency"
      # it_behaves_like "initialize profile for new", "issuer"
      # it_behaves_like "initialize profile for new", "contact_center"
      # it_behaves_like "initialize profile for new", "fedhb"

      it_behaves_like "initialize registration form", :new, {profile_type: "benefit_sponsor"}, "benefit_sponsor"
      it_behaves_like "initialize registration form", :new, {profile_type: "broker_agency"}, "broker_agency"
      # it_behaves_like "initialize profile for new", :new, { profile_type: "issuer" }
      # it_behaves_like "initialize profile for new", :new, { profile_type:  "contact_center" }
      # it_behaves_like "initialize profile for new", :new, { profile_type: "fedhb" }

      describe "for new on broker_agency_portal", dbclean: :after_each do
        context "for new on broker_agency_portal click without user" do

          before :each do
            get :new, params: { profile_type: "broker_agency", portal: true }
          end

          it "should redirect to sign_up page if current user doesn't exist" do
            expect(response.location.include?("users/sign_in")).to eq true
          end

          it "should set the value of portal on form instance to true" do
            expect(assigns(:agency).portal).to eq true
          end
        end

        context "for new on broker_agency_portal click without user" do
          let(:broker_person) { FactoryBot.create(:person, :with_broker_role) }
          let(:broker_user) { FactoryBot.create(:user, person: broker_person) }
          let(:broker_agency_organization) { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_broker_agency_profile, site: site) }
          let(:broker_agency_id) { broker_agency_organization.broker_agency_profile.id }

          before :each do
            broker_person.broker_role.update_attributes!(benefit_sponsors_broker_agency_profile_id: broker_agency_id)
            sign_in broker_user
            get :new, params: { profile_type: "broker_agency", portal: true }
          end

          it "should redirect to show page if current user exists and passes the pundit" do
            expect(response).to redirect_to(profiles_broker_agencies_broker_agency_profile_path(:id => broker_agency_id))
          end

          it "should set the value of portal on form instance to true" do
            expect(assigns(:agency).portal).to eq true
          end
        end
      end
    end

    describe "POST create", dbclean: :after_each do

      context "creating profile" do

        let(:benefit_sponsor_params) do
          {
            :profile_type => "benefit_sponsor",
            :staff_roles_attributes => staff_roles_attributes,
            :organization => benefit_sponsor_organization
          }
        end

        let(:broker_agency_params) do
          {
            :profile_type => "broker_agency",
            :staff_roles_attributes => staff_roles_attributes,
            :organization => broker_organization
          }
        end

        shared_examples_for "store profile for create" do |profile_type|

          before :each do
            site.benefit_markets.first.save!
            user = send("#{profile_type}_user")
            sign_in user if user
            post :create, params: { agency: send("#{profile_type}_params") }
          end

          it "should redirect" do
            expect(response).to have_http_status(:redirect)
          end

          it "should redirect to home page of benefit_sponsor" do
            expect(response.location.include?("tab=home")).to eq true if profile_type == "benefit_sponsor"
          end

          it "should redirect to new for broker agency" do
            expect(response.location.include?("new?profile_type=broker_agency")).to eq true if profile_type == "broker_agency"
          end
        end

        it_behaves_like "store profile for create", "benefit_sponsor"
        it_behaves_like "store profile for create", "broker_agency"
        # it_behaves_like "store profile for create", "issuer"
        # it_behaves_like "store profile for create", "contact_center"
        # it_behaves_like "store profile for create", "fedhb"

        it_behaves_like "initialize registration form", :create, {}, "benefit_sponsor"
        it_behaves_like "initialize registration form", :create, {}, "broker_agency"
        # it_behaves_like "initialize profile for new", :create, { profile_type: "issuer" }
        # it_behaves_like "initialize profile for new", :create, { profile_type: "contact_center" }
        # it_behaves_like "initialize profile for new", :create, { profile_type: "fedhb" }

        shared_examples_for "fail store profile for create if params invalid" do |profile_type|

          before do
            sign_in user
            address_attributes.merge!({
                                        kind: nil
                                      })
            post :create, params: { agency: send("#{profile_type}_params") }
          end

          it "should success" do
            expect(response).to have_http_status(:success)
          end

          it "should render new" do
            expect(response).to render_template :new
          end

          it "should have profile_type in params" do
            expect(controller.params[:agency][:profile_type] == "benefit_sponsor").to eq true if profile_type == "benefit_sponsor"
            expect(controller.params[:agency][:profile_type] == "broker_agency").to eq true if profile_type == "broker_agency"
          end
        end

        it_behaves_like "fail store profile for create if params invalid", "benefit_sponsor"
        it_behaves_like "fail store profile for create if params invalid", "broker_agency"
        # it_behaves_like "fail store profile for create if params invalid", "issuer"
        # it_behaves_like "fail store profile for create if params invalid", "contact_center"
        # it_behaves_like "fail store profile for create if params invalid", "fedhb"

        context "when request includes unpermitted agency keys" do
          let(:benefit_sponsor_params) do
            {
              profile_type: "benefit_sponsor",
              staff_roles_attributes: staff_roles_attributes.merge(
                1 => {
                  first_name: "Injected",
                  last_name: "User",
                  dob: "01/01/1990",
                  status: "hacked_status"
                }
              ),
              organization: benefit_sponsor_organization.merge(
                profile_attributes: employer_profile_attributes.merge(
                  office_locations_attributes: office_locations_attributes.merge(
                    1 => {
                      is_primary: false,
                      unknown_office_key: "drop_me",
                      address_attributes: address_attributes.merge(unknown_address_key: "drop_me"),
                      phone_attributes: phone_attributes.merge(unknown_phone_key: "drop_me")
                    }
                  ),
                  unknown_profile_key: "drop_me"
                ),
                unknown_org_key: "drop_me"
              ),
              unknown_top_level_key: "drop_me"
            }
          end

          before do
            sign_in benefit_sponsor_user
            allow(agency_class).to receive(:for_create).and_call_original
            post :create, params: { agency: benefit_sponsor_params }
          end

          it "filters unpermitted keys before building the registration form" do
            expect(agency_class).to have_received(:for_create) do |attrs|
              expect(attrs[:unknown_top_level_key]).to be_nil
              expect(attrs.dig(:organization, :unknown_org_key)).to be_nil
              expect(attrs.dig(:organization, :profile_attributes, :unknown_profile_key)).to be_nil
              expect(attrs.dig(:organization, :profile_attributes, :office_locations_attributes, "1", :unknown_office_key)).to be_nil
              expect(attrs.dig(:organization, :profile_attributes, :office_locations_attributes, "1", :address_attributes, :unknown_address_key)).to be_nil
              expect(attrs.dig(:organization, :profile_attributes, :office_locations_attributes, "1", :phone_attributes, :unknown_phone_key)).to be_nil
              expect(attrs.dig(:staff_roles_attributes, "1", :status)).to be_nil
            end
          end
        end

        context "when a broker registration names an existing profile and person" do
          let(:existing_agency) { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_broker_agency_profile, site: site) }
          let(:existing_person) { FactoryBot.create(:person, first_name: "Existing", last_name: "Person", dob: Date.new(1970, 1, 1)) }
          let!(:existing_user) { FactoryBot.create(:user, person: existing_person) }

          before do
            site.benefit_markets.first.save!
            @original_legal_name = existing_agency.legal_name
            @original_fein = existing_agency.fein
            params = broker_agency_params.deep_dup
            params[:staff_roles_attributes][0][:person_id] = existing_person.id.to_s
            post :create, params: { id: existing_agency.broker_agency_profile.id.to_s, agency: params }
          end

          it "leaves the existing organization unchanged" do
            existing_agency.reload
            expect(existing_agency.legal_name).to eq @original_legal_name
            expect(existing_agency.fein).to eq @original_fein
            expect(existing_agency.profiles.count).to eq 1
          end

          it "leaves the existing person unchanged" do
            existing_person.reload
            expect([existing_person.first_name, existing_person.last_name, existing_person.dob]).to eq ["Existing", "Person", Date.new(1970, 1, 1)]
            expect(existing_person.emails.map(&:address)).not_to include("t@t.com")
            expect(existing_person.broker_role).to be_nil
          end

          it "creates a new broker agency and a new person" do
            new_agency = BenefitSponsors::Organizations::Organization.where(fein: "237864678").first
            expect(new_agency).to be_present
            expect(new_agency.id).not_to eq existing_agency.id
            new_person = Person.where(first_name: "weuryit", last_name: "uyiwetr").first
            expect(new_person.broker_role.benefit_sponsors_broker_agency_profile_id).to eq new_agency.broker_agency_profile.id
            expect(response.location).to include("new?profile_type=broker_agency")
          end
        end

        context "when a broker registration matches an existing person by name and date of birth" do
          let(:other_agency) { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_broker_agency_profile, site: site) }
          let(:matched_person) { FactoryBot.create(:person, first_name: "weuryit", last_name: "uyiwetr", dob: Date.new(1990, 11, 11)) }

          before do
            site.benefit_markets.first.save!
            matched_person.broker_role = ::BrokerRole.new(provider_kind: "broker", npn: "11112222", benefit_sponsors_broker_agency_profile_id: other_agency.broker_agency_profile.id)
            matched_person.save!
          end

          shared_examples_for "does not take over the matched person" do
            before { post :create, params: { agency: broker_agency_params } }

            it "keeps the matched person's broker role" do
              broker_role = matched_person.reload.broker_role
              expect(broker_role.npn).to eq "11112222"
              expect(broker_role.benefit_sponsors_broker_agency_profile_id).to eq other_agency.broker_agency_profile.id
            end

            it "does not add the registrant's contact details to the matched person" do
              expect(matched_person.reload.emails.map(&:address)).not_to include("t@t.com")
            end

            it "does not create the agency and shows the form again" do
              expect(BenefitSponsors::Organizations::Organization.where(fein: "237864678").count).to eq 0
              expect(response).to render_template :new
            end
          end

          context "and the person belongs to another user" do
            let!(:matched_user) { FactoryBot.create(:user, person: matched_person) }

            it_behaves_like "does not take over the matched person"
          end

          context "and the person has no user account" do
            it_behaves_like "does not take over the matched person"
          end
        end

        context "when an employer registration names another person" do
          let(:other_person) { FactoryBot.create(:person, first_name: "Other", last_name: "Person", dob: Date.new(1970, 1, 1)) }

          before do
            site.benefit_markets.first.save!
            sign_in user
            params = benefit_sponsor_params.deep_dup
            params[:staff_roles_attributes] = { 0 => { person_id: other_person.id.to_s } }
            post :create, params: { agency: params }
          end

          it "does not attach the registration to that person" do
            other_person.reload
            expect(other_person.user_id).to be_nil
            expect(other_person.employer_staff_roles).to be_empty
            expect(BenefitSponsors::Organizations::Organization.where(fein: "237864678").count).to eq 0
          end
        end

        context "when an employer registration uses the signed-in user's own person" do
          let(:own_person) { FactoryBot.create(:person, first_name: "Own", last_name: "Person", dob: Date.new(1980, 2, 2)) }
          let(:own_user) { FactoryBot.create(:user, person: own_person) }

          before do
            site.benefit_markets.first.save!
            sign_in own_user
            params = benefit_sponsor_params.deep_dup
            params[:staff_roles_attributes] = { 0 => { person_id: own_person.id.to_s } }
            post :create, params: { agency: params }
          end

          it "creates the employer with the user's own person as staff" do
            new_employer = BenefitSponsors::Organizations::Organization.where(fein: "237864678").first
            expect(new_employer).to be_present
            expect(own_person.reload.employer_staff_roles.map(&:benefit_sponsor_employer_profile_id)).to include(new_employer.employer_profile.id)
            expect(response.location).to include("tab=home")
          end
        end
      end
    end

    describe "GET edit", dbclean: :after_each do
      let!(:benefit_sponsor) { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_aca_shop_cca_employer_profile, site: site) }
      let!(:benefit_sponsorship) do
        benefit_sponsorship = benefit_sponsor.profiles.first.add_benefit_sponsorship
        benefit_sponsorship.save
      end
      let(:broker_agency)   { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_broker_agency_profile, site: site) }
      let!(:staff_role) {FactoryBot.build(:benefit_sponsor_employer_staff_role, aasm_state: 'is_active', benefit_sponsor_employer_profile_id: benefit_sponsor.profiles.first.id)}
      let!(:employer_staff_roles) { person.employer_staff_roles << staff_role }
      let!(:broker_role) {FactoryBot.build(:broker_role, benefit_sponsors_broker_agency_profile_id: broker_agency.profiles.first.id,person: person)}
      let!(:update_profile) { broker_agency.profiles.first.update_attributes(primary_broker_role_id: broker_role.id)}

      shared_examples_for "initialize profile for edit" do |profile_type|

        before do
          sign_in edit_user
          @id = send(profile_type).profiles.first.id.to_s
          get :edit, params: { id: @id }
        end

        it "should render edit template" do
          expect(response).to render_template("edit")
        end

        it "should return http success" do
          expect(response).to have_http_status(:success)
        end

        it "should initialize agency" do
          expect(assigns(:agency).class).to eq agency_class
        end

        it "should have #{profile_type} as profile type on form" do
          expect(assigns(:agency).profile_type).to eq profile_type
        end

        it "should have nil as profile id on form" do
          expect(assigns(:agency).profile_id).to eq @id
        end
      end

      it_behaves_like "initialize profile for edit", "benefit_sponsor"
      it_behaves_like "initialize profile for edit", "broker_agency"
      # it_behaves_like "initialize profile for new", "issuer"
      # it_behaves_like "initialize profile for new", "contact_center"
      # it_behaves_like "initialize profile for new", "fedhb"

      it_behaves_like "initialize registration form", :edit, { id: "id"}, "benefit_sponsor"
      it_behaves_like "initialize registration form", :edit, { id: "id" }, "broker_agency"
      # it_behaves_like "initialize profile for new", :edit, { profile_type: "issuer" }
      # it_behaves_like "initialize profile for new", :edit, { profile_type: "contact_center" }
      # it_behaves_like "initialize profile for new", :edit, { profile_type: "fedhb" }
    end

    describe "PUT update", dbclean: :after_each do

      context "updating profile" do

        let(:person) { FactoryBot.create :person}

        let(:benefit_sponsor) { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_aca_shop_cca_employer_profile, site: site) }
        let(:broker_agency)   { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_broker_agency_profile, site: site) }

        def make_person_primary_broker
          person.broker_role = ::BrokerRole.new(provider_kind: "broker", npn: "99887766", benefit_sponsors_broker_agency_profile_id: broker_agency.broker_agency_profile.id)
          person.save!
          broker_agency.broker_agency_profile.update_attributes!(primary_broker_role_id: person.broker_role.id)
        end

        let(:benefit_sponsor_params) do
          {
            :id => benefit_sponsor.profiles.first.id,
            :staff_roles_attributes => staff_roles_attributes,
            :organization => benefit_sponsor_organization
          }
        end

        let(:broker_agency_params) do
          {
            :id => broker_agency.profiles.first.id,
            :staff_roles_attributes => staff_roles_attributes,
            :organization => broker_organization
          }
        end

        def sanitize_attributes(profile_type)
          employer_profile_attributes.merge!({
                                               id: send(profile_type).profiles.first.id.to_s
                                             })

          broker_profile_attributes.merge!({
                                             id: send(profile_type).profiles.first.id.to_s
                                           })

          staff_roles_attributes[0].merge!({
                                             person_id: person.id
                                           })
          make_person_primary_broker if profile_type == "broker_agency"
        end

        shared_examples_for "store profile for update" do |profile_type|

          before :each do
            sanitize_attributes(profile_type)
            sign_in update_user
            put :update, params: { agency: send("#{profile_type}_params"), id: send("#{profile_type}_params")[:id] }
          end

          it "should initialize agency" do
            expect(assigns(:agency).class).to eq agency_class
          end

          it "should redirect" do
            expect(response).to have_http_status(:redirect)
          end

          it "should redirect to edit for benefit_sponsor" do
            expect(response.location.include?("/edit")).to eq true if profile_type == "benefit_sponsor"
          end

          it "should redirect to show for broker_agency" do
            expect(response.location.include?("/broker_agency_profiles/")).to eq true if profile_type == "broker_agency"
          end
        end

        it_behaves_like "store profile for update", "benefit_sponsor"
        it_behaves_like "store profile for update", "broker_agency"
        # it_behaves_like "store profile for update", "issuer"
        # it_behaves_like "store profile for update", "contact_center"
        # it_behaves_like "store profile for update", "fedhb"

        shared_examples_for "fail store profile for update if params invalid" do |profile_type|

          before do
            sign_in update_user
            sanitize_attributes(profile_type)
            address_attributes.merge!({
                                        kind: nil
                                      })
            put :update, params: { agency: send("#{profile_type}_params"), id: send("#{profile_type}_params")[:id] }
          end

          it "should redirect" do
            expect(flash[:error]).to match(/Broker Agency information not saved. .*/) if profile_type == "broker_agency"
            expect(flash[:error]).to match(/Employer information not saved. .*/) if profile_type == "benefit_sponsor"
            expect(response).to have_http_status(:redirect)
          end

          it "should redirect to new" do
            expect(response.location.include?("/edit")).to eq true
          end
        end

        it_behaves_like "fail store profile for update if params invalid", "benefit_sponsor"
        it_behaves_like "fail store profile for update if params invalid", "broker_agency"
        # it_behaves_like "fail store profile for update if params invalid", "issuer"
        # it_behaves_like "fail store profile for update if params invalid", "contact_center"
        # it_behaves_like "fail store profile for update if params invalid", "fedhb"

        context "when updating languages_spoken" do
          before :each do
            sanitize_attributes("broker_agency")
            sign_in update_user
            broker_agency.broker_agency_profile.update_attributes!(languages_spoken: ["en"])
          end

          it "persists an array value submitted via the multi-select field" do
            params = broker_agency_params
            params[:organization][:profile_attributes][:languages_spoken] = ["en", "es"]

            put :update, params: { agency: params, id: params[:id] }

            expect(broker_agency.reload.broker_agency_profile.languages_spoken).to match_array(["en", "es"])
          end

          it "does not wipe out an existing value when the field is resubmitted unchanged" do
            params = broker_agency_params
            params[:organization][:profile_attributes][:languages_spoken] = ["en"]

            put :update, params: { agency: params, id: params[:id] }

            expect(broker_agency.reload.broker_agency_profile.languages_spoken).to eq(["en"])
          end
        end

        context "when updating broker contact information" do
          before :each do
            sanitize_attributes("broker_agency")
            sign_in update_user
            person.emails.find_or_initialize_by(kind: "work").update_attributes(address: "old.work@example.com")
          end

          it "persists the submitted work email and phone" do
            params = broker_agency_params.merge(
              contact_information: { work_area_code: "617", work_number: "5551234", work_email: "new.work@example.com" }
            )

            put :update, params: { agency: params, id: params[:id] }

            person.reload
            expect(person.work_email.address).to eq("new.work@example.com")
            expect(person.work_phone.full_phone_number).to eq("6175551234")
          end
        end

        context "when a broker edits another agency's profile" do
          let(:other_agency) { FactoryBot.create(:benefit_sponsors_organizations_general_organization, :with_broker_agency_profile, site: site) }

          before do
            make_person_primary_broker
            sign_in update_user
            @original_legal_name = other_agency.legal_name
            params = broker_agency_params.deep_dup
            params[:id] = other_agency.broker_agency_profile.id.to_s
            params[:organization][:profile_attributes][:id] = other_agency.broker_agency_profile.id.to_s
            put :update, params: { agency: params, id: params[:id] }
          end

          it "does not update the other agency" do
            expect(other_agency.reload.legal_name).to eq @original_legal_name
            expect(response).to have_http_status(:redirect)
            expect(flash[:notice]).to be_nil
          end
        end

        context "when a broker edits their agency with another person's id" do
          let(:other_person) { FactoryBot.create(:person, first_name: "Other", last_name: "Person", dob: Date.new(1970, 1, 1)) }

          before do
            sanitize_attributes("broker_agency")
            sign_in update_user
            params = broker_agency_params.deep_dup
            params[:staff_roles_attributes][0][:person_id] = other_person.id.to_s
            put :update, params: { agency: params, id: params[:id] }
          end

          it "does not update the other person" do
            other_person.reload
            expect([other_person.first_name, other_person.last_name, other_person.dob]).to eq ["Other", "Person", Date.new(1970, 1, 1)]
            expect(other_person.emails.map(&:address)).not_to include("t@t.com")
            expect(flash[:error]).to match(/Broker Agency information not saved/)
          end
        end

        context "when an admin edits a broker agency profile" do
          let(:admin_person) { FactoryBot.create(:person) }
          let(:admin_user) { FactoryBot.create(:user, :with_hbx_staff_role, person: admin_person) }

          before do
            FactoryBot.create(:hbx_staff_role, person: admin_person, permission_id: permission.id)
            sanitize_attributes("broker_agency")
            sign_in admin_user
            put :update, params: { agency: broker_agency_params, id: broker_agency_params[:id] }
          end

          context "with permission to modify admin tabs" do
            let(:permission) { FactoryBot.create(:permission, :hbx_staff) }

            it "updates the agency" do
              expect(broker_agency.reload.legal_name).to eq "uweyrtuo"
              expect(flash[:notice]).to eq "Broker Agency Profile successfully Updated."
            end
          end

          context "without permission to modify admin tabs" do
            let(:permission) { FactoryBot.create(:permission, :hbx_read_only) }

            it "does not update the agency" do
              expect(broker_agency.reload.legal_name).not_to eq "uweyrtuo"
              expect(flash[:notice]).to be_nil
            end
          end
        end
      end
    end
  end
end
